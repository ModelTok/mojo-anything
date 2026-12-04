"""Offline (no API): how many bodies that failed to compile does autofix.py repair for free?
Takes the bodies verify_store.py dropped (bodies.before-verify.json minus bodies.json), splices them
over the clean store, and loops: check, autofix each failing body from its errors, drop the ones no
rule changed. Prints fixed counts and rules used. --save adds the fixed bodies to the store."""
import collections, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import autofix, fill

B = fill.B
idx = json.load(open(os.path.join(B, "skeleton_index.json")))
store = json.load(open(os.path.join(B, "bodies.json")))
before = json.load(open(os.path.join(B, "bodies.before-verify.json")))
elab_bad = json.load(open(os.path.join(B, "elab_dropped.json"))) if os.path.exists(os.path.join(B, "elab_dropped.json")) else {}
cand = {k: v["body"] for k, v in before.items() if k not in store and k not in elab_bad}
fields = {s: {m for _, m, _, _ in fl} for s, fl in idx["fields"].items()}
base = open(os.path.join(B, "skeleton", "pkg", "ep", "__init__.mojo")).read()
base, _ = fill.splice(base, {k: v["body"] for k, v in store.items()}, idx)
prelude = open(os.path.join(B, "skeleton", "pkg", "ep", "prelude.mojo")).read()
work = os.path.join(B, "autofix_eval")
os.makedirs(work, exist_ok=True)
active, rules, gave_up = dict(cand), collections.Counter(), {}
clean = False
for rnd in range(12):
    text, spans = fill.splice(base, active, idx)
    rc, errs, log = fill.check(text, prelude, work)
    lines = text.splitlines()
    per = collections.defaultdict(list)
    for l in log.splitlines():
        m = re.match(r"^(.+?):(\d+):(\d+): error: (.*)$", l)
        if not m or not m.group(1).endswith("__init__.mojo"):
            continue
        ln, col = int(m.group(2)), int(m.group(3))
        for k, (lo, hi) in spans.items():
            if lo < ln <= hi:
                bi = ln - lo  # 1-based body line
                pad = len(lines[ln - 1]) - len(active[k][bi - 1]) if bi - 1 < len(active[k]) else 0
                per[k].append((bi, col - pad, m.group(4)))
    if rc == 0 and not per:
        clean = True
        break
    if not per:
        print("errors outside the candidate bodies; stop"); break
    for k, es in per.items():
        new, applied = autofix.fix(active[k], es, lambda t: fields.get(t))
        if applied:
            active[k] = new
            rules.update(applied)
        else:
            gave_up[k] = es[0][2][:120]
            active.pop(k)
    print(f"round {rnd}: {len(per)} bodies with errors, {len(active)} still in play", flush=True)
print(f"autofix: {len(active)} of {len(cand)} failing bodies now compile, no API call; rules {dict(rules)}")
print("first errors left:", collections.Counter(re.sub(r"'[^']*'", "'X'", v)[:70] for v in gave_up.values()).most_common(8))
if not clean:
    sys.exit("autofix loop ended without a clean check; nothing saved")
if "--save" in sys.argv:
    import store as store_mod
    print("store now", store_mod.update(add={k: dict(before[k], body=body, status="compiled", autofix=True)
                                             for k, body in active.items()}, why="autofix"))
