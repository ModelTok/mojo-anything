"""F6: coverage curves and rule-only function shares from mine.py's output.

Usage: python3 evolve/whole/feasibility/f6/analyse.py
Reads .out/units/*.json, writes coverage.json and top_idioms.json next to this script.
In-sample: the table is mined from and measured on all bodies. Held-out: the table is mined from
the units whose path hashes even and measured on the others (a new file's view of the table).
"""
import glob, hashlib, json, os
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
DEPTHS = ("2", "3", "4")
TOPS = (100, 1000, 10000)
RULE_TOPS = (50, 500, 1000)

units = []
examples = {}
funcs = {}
for p in sorted(glob.glob(os.path.join(HERE, ".out", "units", "*.json"))):
    d = json.load(open(p))
    half = int(hashlib.md5(os.path.basename(p).encode()).hexdigest(), 16) % 2
    for usr, f in d["functions"].items():
        if usr not in funcs:
            f["half"] = half
            funcs[usr] = f
    for i, v in d["examples"].items():
        examples.setdefault(i, v)
    units.append((os.path.basename(p), d.get("errors"), len(d["functions"])))


def counts(kind, depth, half=None):
    c = Counter()
    for f in funcs.values():
        if half is None or f["half"] == half:
            c.update(f[kind][depth])
    return c


def curve(c_train, c_test):
    ranked = [i for i, _ in c_train.most_common()]
    total = sum(c_test.values())
    out = {"nodes": total, "distinct": len(c_test)}
    for t in TOPS:
        top = set(ranked[:t])
        out[f"top{t}"] = round(sum(n for i, n in c_test.items() if i in top) / total, 4) if total else 0
    return out


def rule_only(c_train, depth, half=None):
    ranked = [i for i, _ in c_train.most_common()]
    fs = [f for f in funcs.values() if half is None or f["half"] == half]
    nonempty = [f for f in fs if f["stmts"][depth]]
    out = {"functions": len(fs), "with_statements": len(nonempty)}
    for t in RULE_TOPS:
        top = set(ranked[:t])
        ok = [f for f in nonempty if all(i in top for i in f["stmts"][depth])]
        out[f"top{t}"] = round(len(ok) / len(nonempty), 4) if nonempty else 0
        out[f"top{t}_count"] = len(ok)
        out[f"top{t}_stmt_share"] = round(sum(len(f["stmts"][depth]) for f in ok) /
                                          max(1, sum(len(f["stmts"][depth]) for f in nonempty)), 4)
    return out


res = {"units": len(units), "units_with_errors": sum(1 for u in units if u[1]), "functions": len(funcs),
       "in_sample": {}, "held_out": {}}
top = {}
for depth in DEPTHS:
    for kind in ("stmts", "exprs"):
        c = counts(kind, depth)
        res["in_sample"][f"{kind}_d{depth}"] = curve(c, c)
        tr, te = counts(kind, depth, 0), counts(kind, depth, 1)
        res["held_out"][f"{kind}_d{depth}"] = curve(tr, te)
        if kind == "stmts":
            res["in_sample"][f"rule_only_d{depth}"] = rule_only(c, depth)
            res["held_out"][f"rule_only_d{depth}"] = rule_only(tr, depth, 1)
            top[f"d{depth}"] = [{"rank": r + 1, "count": n, "share": round(n / sum(c.values()), 4),
                                 "idiom": examples[i][0], "example": examples[i][1]}
                                for r, (i, n) in enumerate(c.most_common(50))]
json.dump(res, open(os.path.join(HERE, "coverage.json"), "w"), indent=1)
json.dump(top, open(os.path.join(HERE, "top_idioms.json"), "w"), indent=1)
print(json.dumps(res, indent=1))
