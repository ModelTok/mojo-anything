"""Print a few recorded cases (truncated) and counts of markers, for eyeballing the format."""
import glob, json, os, re, sys
from collections import Counter

B = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".build")
sk = json.load(open(os.path.join(B, "skeleton_index.json")))["functions"]
pat = sys.argv[1] if len(sys.argv) > 1 else "Psychrometrics::PsyRhoAirFnPbTdbW"
n = 0
for fid, f in sk.items():
    if re.search(pat, f["cpp"]):
        p = os.path.join(B, "rec", "cases", fid + ".jsonl")
        if os.path.exists(p):
            line = open(p).readline()
            print(fid, f["cpp"], len(line))
            print("  ", line[:900])
            n += 1
            if n >= 4:
                break
marks = Counter()
raised = Counter()
for p in glob.glob(os.path.join(B, "rec", "cases", "*.jsonl"))[:3000]:
    for line in open(p, "rb"):
        for m in re.findall(rb'\{"\$(ptr|opaque|num|bytes|u64)":("[^"]{0,60}"|null)', line):
            marks[(m[0].decode(), m[1].decode()[:60])] += 1
        r = re.search(rb'"raised":("[^"]{0,120}")\}\n?$', line)
        if r:
            raised[r.group(1).decode()] += 1
for k, v in marks.most_common(30):
    print(v, k)
print("raised:", raised.most_common(5))
