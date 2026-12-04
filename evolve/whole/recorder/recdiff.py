"""Compare two recordings (rec.jsonl, rec2.jsonl) of one run: first differing records and where.
Also prints the size of records per function (largest first)."""
import json, os, re, sys
from collections import Counter

d = sys.argv[1]
a = open(os.path.join(d, "rec.jsonl"), "rb").read().split(b"\n")
b = open(os.path.join(d, "rec2.jsonl"), "rb").read().split(b"\n")
print("records", len(a), len(b))
size = Counter()
n = Counter()
big = Counter()
for x in a:
    m = re.match(rb'\{"f":"(F\d+)"', x)
    if m:
        size[m.group(1).decode()] += len(x)
        n[m.group(1).decode()] += 1
        if b'"too_big"' in x[:120]:
            big[m.group(1).decode()] += 1
sk = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.build/skeleton_index.json")))["functions"]
for f, s in size.most_common(15):
    print(f"{s/1e6:8.1f} MB {n[f]:3d} rec {big[f]:3d} big {f} {sk[f]['cpp']}")
shown = 0
for i, (x, y) in enumerate(zip(a, b)):
    if x != y:
        k = next(j for j in range(min(len(x), len(y))) if x[j] != y[j]) if x[:min(len(x), len(y))] != y[:min(len(x), len(y))] else min(len(x), len(y))
        key = x.rfind(b'"', 0, max(0, k - 1))
        ctx = x[max(0, k - 250):k + 60]
        print("line", i, x[:60], "\n  A:", ctx, "\n  B:", y[max(0, k - 250):k + 60])
        shown += 1
        if shown >= 4:
            break
