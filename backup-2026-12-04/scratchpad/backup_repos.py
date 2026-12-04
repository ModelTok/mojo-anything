"""Push every piece of unsaved git work to backup branches on each repo's own `origin`, without touching any working
tree, index or checked-out branch.

    python backup_repos.py ROOT [ROOT...] [--push] [--no-verify] [--only SUBSTR]

Per repository (each found .git directory, plus all its worktrees):
  - each local branch with commits on no remote   -> origin backup/<DATE>/<branch>
  - each stash                                     -> origin backup/<DATE>/stash-<n>-<branch of the stash>
  - each worktree with uncommitted changes         -> a snapshot commit on top of its HEAD (built in a temporary
    index, gitignored files left out), pushed to origin backup/<DATE>/wip/<branch or worktree folder>
Files kept out of snapshots: over 90 MB, names that hold secrets, or text matching a key pattern. They are listed.
Without --push it only reports. Writes a JSON report next to this script.
"""
import json, os, re, subprocess, sys, tempfile, time

DATE = time.strftime("%Y%m%d")
BIG = 90 * 1024 * 1024
SECRET_NAME = re.compile(r"(^|/)(\.env(\..*)?|.*\.token|\.github_token|credentials[^/]*\.json|.*\.pem|.*\.key|id_rsa.*|id_ed25519.*|"
                         r"settings\.local\.json|\.npmrc|\.pypirc|.*\.p12|.*\.pfx|\.wrangler/.*|.*secret[^/]*)$", re.I)
SECRET_TEXT = re.compile(rb"(sk-or-v1-[0-9a-f]{20,}|sk-ant-[A-Za-z0-9_-]{20,}|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|"
                         rb"AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|xox[bp]-[0-9A-Za-z-]{20,}|sk_live_[0-9A-Za-z]{20,})")
a = sys.argv[1:]
PUSH, NOVERIFY = "--push" in a, "--no-verify" in a
REMOTE = {}
SKIP_WT = a[a.index("--skip-wt") + 1] if "--skip-wt" in a else None
ONLY = a[a.index("--only") + 1] if "--only" in a else None
roots = [x for i, x in enumerate(a) if not x.startswith("--") and (i == 0 or a[i - 1] not in ("--only", "--skip-wt"))]


def git(cwd, *args, env=None, check=True, inp=None):
    r = subprocess.run(["git", "-C", cwd, *args], capture_output=True, env=env, input=inp)
    if check and r.returncode:
        raise RuntimeError(f"git {' '.join(args)}: {r.stderr.decode(errors='replace').strip()[:400]}")
    return r.stdout.decode(errors="replace")


def repos():
    seen = []
    for root in roots:
        for dp, dns, fns in os.walk(root):
            depth = dp[len(root):].count(os.sep)
            if ".git" in dns:
                seen.append(dp)
            dns[:] = [d for d in dns if d not in (".git", "node_modules", "target", ".pixi", ".venv", "wt", "worktrees", "build")
                      and not d.startswith(".mojo")] if depth < 4 else []
    return sorted(set(seen))


OWNERS = {"tokarzewski", "modeltok", "arkinpl"}


def pick_remote(repo):
    """The remote to back up to: one on GitHub under an owner this account controls (origin first), or a non-GitHub
    origin (a work server). Never a third party's repository or a local path. None when there is none."""
    names = git(repo, "remote", check=False).split()
    for n in sorted(names, key=lambda n: (n != "origin", n)):
        url = git(repo, "remote", "get-url", n, check=False).strip()
        m = re.search(r"github\.com[:/]([^/]+)/", url)
        if m and m.group(1).lower() in OWNERS:
            return n, url
        if n == "origin" and url and not m and not url.startswith(("/", ".", "C:", "c:")) and "://" in url or (n == "origin" and url.startswith("git@") and not m):
            return n, url
    return None, ", ".join(f"{n}={git(repo, 'remote', 'get-url', n, check=False).strip()}" for n in names) or "no remote"


def push(repo, src, dst, log):
    if not PUSH:
        log.append(f"would push {src[:12]} -> {dst}")
        return True
    args = ["push", REMOTE[repo], f"{src}:refs/heads/{dst}"] + (["--no-verify"] if NOVERIFY else [])
    r = subprocess.run(["git", "-C", repo, *args], capture_output=True, timeout=3600)
    ok = r.returncode == 0
    log.append(("pushed " if ok else "FAILED ") + dst + ("" if ok else ": " + r.stderr.decode(errors="replace").strip()[-300:]))
    return ok


def snapshot(wt, name, log, report):
    status = git(wt, "status", "--porcelain", "-uall", "--ignore-submodules")
    if not status.strip():
        return
    head = git(wt, "rev-parse", "HEAD", check=False).strip() or None
    fd, tmp = tempfile.mkstemp(prefix="bk-index-")
    os.close(fd)
    os.remove(tmp)
    env = dict(os.environ, GIT_INDEX_FILE=tmp)
    try:
        if head:
            git(wt, "read-tree", "HEAD", env=env)
        git(wt, "add", "-A", "--", ".", env=env, check=False)
        changed = [l for l in git(wt, "diff", "--cached", "--name-only", "--no-renames", "--diff-filter=AM", *(["HEAD"] if head else []), env=env).splitlines() if l]
        drop = []
        for f in changed:
            p = os.path.join(wt, f)
            why = None
            if SECRET_NAME.search(f):
                why = "secret name"
            elif os.path.isfile(p) and os.path.getsize(p) > BIG:
                why = f"{os.path.getsize(p) // 2**20} MB"
            elif os.path.isfile(p) and os.path.getsize(p) < 5 * 2**20:
                with open(p, "rb") as fh:
                    if SECRET_TEXT.search(fh.read()):
                        why = "key-like text"
            if why:
                drop.append((f, why))
        for f, _ in drop:
            git(wt, "rm", "--cached", "-q", "--", f, env=env, check=False)
        report["dropped"] += [f"{wt}: {f} ({w})" for f, w in drop]
        tree = git(wt, "write-tree", env=env).strip()
        if head and tree == git(wt, "rev-parse", "HEAD^{tree}").strip():
            return
        msg = f"backup: uncommitted work in {wt} on {DATE} (snapshot, not reviewed)\n\nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>\n"
        commit = git(wt, "commit-tree", tree, *(["-p", head] if head else []), "-F", "-", inp=msg.encode()).strip()
        n = len(changed) - len(drop)
        log.append(f"snapshot {wt}: {n} files, {len(drop)} kept out")
        push(wt, commit, f"backup/{DATE}/wip/{name}", log)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


def main():
    report = {"repos": {}, "dropped": [], "no_origin": [], "errors": []}
    for repo in repos():
        if ONLY and ONLY not in repo:
            continue
        log = []
        try:
            rem, url = pick_remote(repo)
            if not rem:
                report["no_origin"].append(f"{repo} ({url})")
                continue
            REMOTE[repo] = rem
            log.append(f"remote {rem} {url}")
            git(repo, "fetch", "--quiet", rem, check=False)
            for b in git(repo, "for-each-ref", "--format=%(refname:short)", "refs/heads").split():
                if git(repo, "rev-list", "--count", b, "--not", "--remotes").strip() != "0":
                    push(repo, b, f"backup/{DATE}/{b}", log)
            for line in git(repo, "stash", "list", "--format=%gd %H %gs").splitlines():
                ref, h, desc = line.split(" ", 2)
                n = re.search(r"\{(\d+)\}", ref).group(1)
                on = re.sub(r"[^\w./-]+", "-", (re.search(r"[Oo]n ([^:]+):", desc) or re.search(r"(\S+)", desc)).group(1))
                push(repo, h, f"backup/{DATE}/stash-{n}-{on}", log)
            for block in git(repo, "worktree", "list", "--porcelain").split("\n\n"):
                m = re.search(r"^worktree (.+)$", block, re.M)
                if not m or "bare" in block.splitlines() or not os.path.isdir(m.group(1)):
                    continue
                wt = m.group(1)
                br = re.search(r"^branch refs/heads/(.+)$", block, re.M)
                name = br.group(1) if br else "detached-" + os.path.basename(wt)
                REMOTE[wt] = rem
                if SKIP_WT and SKIP_WT in wt:
                    log.append(f"skipped snapshot of {wt}")
                    continue
                snapshot(wt, name, log, report)
        except Exception as e:  # keep going; every failure is reported
            report["errors"].append(f"{repo}: {e}")
        if log:
            report["repos"][repo] = log
            print(f"== {repo}\n  " + "\n  ".join(log), flush=True)
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), f"backup_report_{'push' if PUSH else 'dry'}_{os.name}.json")
    json.dump(report, open(out, "w"), indent=1)
    print("\nno origin:", report["no_origin"], "\nkept out:", *report["dropped"], "\nerrors:", *report["errors"], sep="\n")


if __name__ == "__main__":
    main()
