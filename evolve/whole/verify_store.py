"""Checks every stored body (bodies.json) against the current skeleton with `mojo package`, drops
the ones with errors until the package is clean, and saves the store. Dropped functions become fill
candidates again. Writes .build/verify_store.json (dropped ids with their first errors).

    python3 evolve/whole/verify_store.py [--dry]
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill  # noqa: E402

B = fill.B
idx = json.load(open(os.path.join(B, "skeleton_index.json")))
store = json.load(open(os.path.join(B, "bodies.json")))
base = open(os.path.join(B, "skeleton", "pkg", "ep", "__init__.mojo")).read()
prelude = open(os.path.join(B, "skeleton", "pkg", "ep", "prelude.mojo")).read()
work = os.path.join(B, "verify_store")
os.makedirs(work, exist_ok=True)
active = {k: v["body"] for k, v in store.items()}
dropped, passes = {}, 0
while True:
    passes += 1
    text, spans = fill.splice(base, active, idx)
    rc, errs, log = fill.check(text, prelude, work)
    if rc == 0 and not errs:
        break
    hit = {}
    for ln, msg in errs:
        for k, (lo, hi) in spans.items():
            if lo <= ln <= hi:
                hit.setdefault(k, []).append(f"line {ln - lo}: {msg}")
    if not hit:
        open(os.path.join(work, "unmapped.log"), "w").write(log)
        sys.exit(f"the skeleton fails outside the stored bodies (rc {rc}); see {work}/unmapped.log")
    for k, e in hit.items():
        dropped[k] = e[:4]
        active.pop(k)
    print(f"pass {passes}: {len(errs)} errors, dropped {len(hit)}, {len(active)} left", flush=True)
print(f"clean after {passes} passes: {len(active)} of {len(store)} stored bodies compile; dropped {len(dropped)}")
json.dump(dropped, open(os.path.join(B, "verify_store.json"), "w"), indent=1)
if "--dry" not in sys.argv:
    import store as store_mod
    print("store now", store_mod.update(remove=list(dropped), why="verify_store drops"))
