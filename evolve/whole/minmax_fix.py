"""Rewrites stored bodies that call Mojo's builtin min/max to the ObjexxFCL-order min_/max_ (prelude,
from glossary/objexx/Fmath.mojo). The builtins differ from `a < b ? a : b` when an operand is NaN
(F6246 kept a NaN where C++ gives W/2.001). Each rewritten body must still pass `mojo package`;
a body that fails is left as it was and listed. Writes .build/minmax_fix.json.

    python3 evolve/whole/minmax_fix.py [--dry]
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill, store  # noqa: E402

B = fill.B
PAT = re.compile(r"(?<![\w.])(min|max)\(")
dry = "--dry" in sys.argv
idx = json.load(open(os.path.join(B, "skeleton_index.json")))
cur = store.load()
base = open(os.path.join(B, "skeleton", "pkg", "ep", "__init__.mojo")).read()
prelude = open(os.path.join(B, "skeleton", "pkg", "ep", "prelude.mojo")).read()
assert "min_, max_" in prelude, "prelude lacks the min_/max_ import; rerun skeleton.py"
work = os.path.join(B, "minmax_fix")
os.makedirs(work, exist_ok=True)

cand = {}
for k, v in cur.items():
    t = "\n".join(v["body"])
    if PAT.search(t):
        cand[k] = PAT.sub(lambda m: m.group(1) + "_(", t).split("\n")
print(f"{len(cand)} bodies call builtin min/max", flush=True)

active = {k: v["body"] for k, v in cur.items()}
trial = dict(cand)
reverted = {}
while True:
    text, spans = fill.splice(base, {**active, **trial}, idx)
    rc, errs, log = fill.check(text, prelude, work)
    if rc == 0 and not errs:
        break
    hit = {}
    for ln, msg in errs:
        for k, (lo, hi) in spans.items():
            if lo <= ln <= hi:
                hit.setdefault(k, []).append(f"line {ln - lo}: {msg}")
    bad = {k: e for k, e in hit.items() if k in trial}
    if not bad:
        open(os.path.join(work, "unmapped.log"), "w").write(log)
        sys.exit(f"errors outside the rewritten bodies (rc {rc}, {len(hit)} other bodies); see {work}/unmapped.log")
    for k, e in bad.items():
        reverted[k] = e[:3]
        trial.pop(k)
    print(f"reverted {len(bad)}, {len(trial)} rewrites left", flush=True)

json.dump({"rewritten": sorted(trial), "reverted": reverted}, open(os.path.join(B, "minmax_fix.json"), "w"), indent=1)
print(f"{len(trial)} rewritten and compiling, {len(reverted)} kept as they were")
if not dry and trial:
    add = {k: {**cur[k], "body": b, "run": cur[k].get("run", "") + "+minmax"} for k, b in trial.items()}
    print("store size", store.update(add=add, why="minmax_fix: builtin min/max -> ObjexxFCL-order min_/max_"))
