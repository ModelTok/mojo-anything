"""Compiles every unique Mojo output of the transpilers SFT datasets with `mojo package` (Mojo 1.2).
Usage: python3 sft_compile.py <dataset dir> <work dir> <mojo binary>"""
import collections, concurrent.futures as cf, glob, hashlib, json, os, re, subprocess, sys

src, work, mojo = sys.argv[1:4]
FENCE = re.compile(r"```mojo\n(.*?)```", re.S)
outs = {}  # hash -> (code, [files])
SRC = os.environ.get("SRC", "train")
rows = []
if SRC == "acq":
    rows = [("mojo_acquisition.json", r["output"]) for r in json.load(open(os.path.join(src, "mojo_acquisition.json")))]
else:
    for f in sorted(glob.glob(os.path.join(src, "train_translation*.jsonl"))):
        rows += [(f, json.loads(l)["output"]) for l in open(f) if l.strip()]
for f, o in rows:
    if True:
        m = FENCE.search(o)
        code = m.group(1) if m else o
        h = hashlib.sha1(code.encode()).hexdigest()[:12]
        outs.setdefault(h, (code, []))[1].append(os.path.basename(f))
print(len(outs), "unique outputs", flush=True)


def run(h):
    d = os.path.join(work, h, "p")
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "__init__.mojo"), "w").write(outs[h][0])
    r = subprocess.run([mojo, "package", d, "-o", os.path.join(work, h, "p.mojoc")],
                       capture_output=True, text=True, timeout=300)
    errs = [l for l in (r.stdout + r.stderr).splitlines() if ": error:" in l]
    if r.returncode and any(k in "".join(errs) for k in ("file scope", "global variables", "must be contained in a function", "not supported within packages")):
        # a fragment of statements: try it as the body of main(), imports and defs kept at top level
        code = outs[h][0].split("\n")
        top = [l for l in code if re.match(r"(from |import |@|def |struct |trait |comptime |alias )", l)]
        top_end = 0
        head, body, in_def = [], [], False
        for l in code:
            if re.match(r"(from |import )", l):
                head.append(l); in_def = False
            elif re.match(r"(@|def |struct |trait |fn )", l):
                head.append(l); in_def = True
            elif in_def and (l.startswith(" ") or not l.strip()):
                head.append(l)
            else:
                in_def = False; body.append("    " + l)
        d2 = os.path.join(work, h, "m")
        os.makedirs(d2, exist_ok=True)
        open(os.path.join(d2, "main.mojo"), "w").write("\n".join(head) + "\n\ndef main() raises:\n" + "\n".join(body) + "\n    pass\n")
        r = subprocess.run([mojo, "build", os.path.join(d2, "main.mojo"), "-o", os.path.join(d2, "a.out")],
                           capture_output=True, text=True, timeout=300, cwd=d2)
        errs = [l for l in (r.stdout + r.stderr).splitlines() if ": error:" in l]
    return h, r.returncode, errs


res = {}
with cf.ThreadPoolExecutor(8) as ex:
    for h, rc, errs in ex.map(run, outs):
        res[h] = (rc, errs)
ok = [h for h, (rc, e) in res.items() if rc == 0]
print(f"compile OK: {len(ok)} of {len(res)} unique outputs")
per = collections.Counter()
tot = collections.Counter()
for h, (rc, e) in res.items():
    for f in set(outs[h][1]):
        tot[f] += 1
        per[f] += rc == 0
for f in sorted(tot):
    print(f"  {f}: {per[f]}/{tot[f]}")
cat = collections.Counter()
for h, (rc, e) in res.items():
    if rc:
        msg = e[0].split(": error:", 1)[1].strip() if e else "no error line"
        msg = re.sub(r"'[^']*'", "'X'", msg)
        cat[msg] += 1
print("first-error categories:")
for m, n in cat.most_common(20):
    print(f"  {n:4} {m}")
json.dump({h: {"rc": rc, "errs": e[:5], "files": outs[h][1]} for h, (rc, e) in res.items()},
          open(os.path.join(work, "result.json"), "w"), indent=0)
