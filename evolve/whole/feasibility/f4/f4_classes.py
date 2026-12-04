"""F4 report numbers: clone classes of keys.json, size distribution, largest classes, and 30 sampled
pairs from multi-member classes written side by side to pairs.md.

Usage: python3 evolve/whole/feasibility/f4/f4_classes.py
"""
import collections, json, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__))
WHOLE = os.path.dirname(os.path.dirname(HERE))
B = os.path.join(WHOLE, ".build")
EP = os.path.expanduser("~/github/EnergyPlus")
keys = json.load(open(os.path.join(HERE, "keys.json")))
idx = json.load(open(os.path.join(B, "skeleton_index.json")))["functions"]
missing = json.load(open(os.path.join(HERE, "missing.json")))


def cpp(fid):
    b = idx[fid]["body"]
    return open(os.path.join(EP, b["file"]), errors="replace").read().splitlines()[b["start"] - 1:b["end"]]


def stats(sel, label):
    cls = collections.defaultdict(list)
    for f in sel:
        cls[keys[f]["key"]].append(f)
    sizes = collections.Counter(len(v) for v in cls.values())
    multi = sum(len(v) for v in cls.values() if len(v) >= 2)
    dup = sum(len(v) - 1 for v in cls.values())
    print(f"## {label}: {len(sel)} functions, {len(cls)} classes, {multi} in classes of 2+ "
          f"({100 * multi / len(sel):.1f}%), beyond-first duplicates {dup}")
    dist = collections.Counter()
    for n, c in sizes.items():
        b = "1" if n == 1 else "2" if n == 2 else "3-4" if n <= 4 else "5-9" if n <= 9 else "10-49" if n <= 49 else "50+"
        dist[b] += c
    print("size distribution (classes):", dict(sorted(dist.items(), key=lambda x: ["1", "2", "3-4", "5-9", "10-49", "50+"].index(x[0]))))
    return cls


ok = [f for f, v in keys.items() if "key" in v]
err = [f for f, v in keys.items() if "key" not in v]
print(f"keyed {len(ok)}, key errors {len(err)}, not reached {len(missing)}, usr mismatches "
      f"{sum(1 for f in ok if not keys[f].get('usr_match'))}")
allc = stats(ok, "all functions")
small = [f for f in ok if keys[f]["lines"] <= 80]
smallc = stats(small, "<= 80 lines (the anon.py population)")
nontriv = [f for f in ok if keys[f]["len"] > 12]
stats(nontriv, "bodies of more than 12 AST items (excluding empty and one-statement bodies)")

print("\n## 20 largest classes (all functions)")
print("| size | lines | example | C++ (first lines) |\n|---|---|---|---|")
for k, v in sorted(allc.items(), key=lambda x: -len(x[1]))[:20]:
    f = v[0]
    txt = " ".join(x.strip() for x in cpp(f))[:110].replace("|", "\\|")
    print(f"| {len(v)} | {keys[f]['lines']} | {f} `{idx[f]['cpp']}` | `{txt}` |")

rnd = random.Random(4)
multi = [v for v in allc.values() if len(v) >= 2]
pairs = []
# 30 pairs, one per class, weighted to non-trivial bodies: 15 from bodies over 12 AST items, 15 from any
big = [v for v in multi if keys[v[0]]["len"] > 12]
for pool, n in ((big, 15), (multi, 15)):
    for v in rnd.sample(pool, n):
        a, b = rnd.sample(v, 2)
        pairs.append((a, b))
with open(os.path.join(HERE, "pairs.md"), "w") as o:
    for i, (a, b) in enumerate(pairs, 1):
        o.write(f"## Pair {i}: {a} `{idx[a]['cpp']}` / {b} `{idx[b]['cpp']}` (class size {len(allc[keys[a]['key']])}, {keys[a]['len']} AST items)\n\n")
        diff = {r: (keys[a]["roles"][r][0], keys[b]["roles"].get(r, ["?"])[0]) for r in keys[a]["roles"]
                if keys[a]["roles"][r][0] != keys[b]["roles"].get(r, ["?"])[0]}
        ld = [(x, y) for x, y in zip(keys[a]["lits"], keys[b]["lits"]) if x != y]
        o.write(f"renamed: {diff}\n\nliterals differing: {ld}\n\n")
        o.write("```cpp\n" + "\n".join(cpp(a)) + "\n```\n\n```cpp\n" + "\n".join(cpp(b)) + "\n```\n\n")
print(f"\nwrote {len(pairs)} pairs to pairs.md")
json.dump({k: v for k, v in allc.items() if len(v) >= 2}, open(os.path.join(HERE, "classes.json"), "w"), indent=0)
