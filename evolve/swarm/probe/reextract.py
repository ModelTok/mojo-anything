"""Re-extract a recorded run's latest replies with today's extract, then judge them (no API calls)."""
import glob, os, re, sys

SW = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, SW)
import judge  # noqa: E402
import swarm  # noqa: E402

run, name = sys.argv[1], sys.argv[2]
d = os.path.join(SW, "..", run)
S = judge.Slice(name)
files = judge.load_dir(os.path.join(d, "chunks"))
latest = {}
for p in sorted(glob.glob(os.path.join(d, "reply-r*-*.txt"))):
    r, stem = re.match(r"reply-r(\d+)-(.+)\.txt", os.path.basename(p)).groups()
    latest.setdefault(stem, []).append((int(r), p))
for fid in S.fns:
    stem = fid.replace("::", "__").replace("~", "_")
    for _, p in sorted(latest.get(stem, []), reverse=True):
        got = swarm.extract(S, fid, open(p, encoding="utf-8").read())
        if got:
            files[fid] = got
            break
r = judge.judge(name, files, isolated_too=False)
ok = sum(1 for v in r["glued"].values() if v[0] == v[1])
print(f"{run}: {ok}/{len(r['glued'])} functions pass glued after re-extract")
for k, v in r["glued"].items():
    if v[0] != v[1]:
        print("  fail", k, v)
