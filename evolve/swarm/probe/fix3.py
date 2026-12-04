import os

D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EV = os.path.dirname(D)


def edit(p, pairs):
    s = open(p, encoding="utf-8").read()
    for a, b in pairs:
        assert s.count(a) == 1, (p, a[:80])
        s = s.replace(a, b)
    open(p, "w", encoding="utf-8", newline="\n").write(s)


edit(os.path.join(D, "judge.py"), [
    ('''    for b in pre_swap:
        swap(b, "does not build alone (see its isolated build error)")''',
     '''    for b in pre_swap:
        swap(b, "does not build alone (see its isolated build error)")
    # A function with no chunk at all gets the same stand-in as one that does not build, so a
    # model gains nothing by sending a broken chunk instead of none; it scores 0 too.
    missing = [f for f in S.fns if f not in chunk_files]
    for b in missing:
        bodies[b] = refs.get(b) or replay_stub(S, S.fns[b], all_calls.get(b, []) + [dict(c, fn=b) for c in S.cases[b]])'''),
    ('''    for b in swapped:
        res[b] = [0, len(S.cases[b])]
    return (res, fails), swapped, errors''',
     '''    for b in swapped + missing:
        res[b] = [0, len(S.cases[b])]
    return (res, fails), swapped, errors'''),
    ('''    for e in S.sl["entry"]:
        out["entry"][0] += out["glued"][e][0]
        out["entry"][1] += out["glued"][e][1]
    return out''',
     '''    for e in S.sl["entry"]:
        out["entry"][0] += out["glued"][e][0]
        out["entry"][1] += out["glued"][e][1]
    # End to end only counts when no stand-in sat inside the glued module.
    out["missing"] = [f for f in S.fns if f not in chunk_files]
    out["entry_clean"] = out["entry"] if not (out["swapped"] or out["missing"]) else [0, out["entry"][1]]
    return out'''),
])

edit(os.path.join(EV, "search.py"), [
    ('''    return min(MAX_SWARM_USD, one * (1 + p["repair"] + (1 if p.get("final_agent") else 0)))''',
     '''    return one * (1 + p["repair"] + (1 if p.get("final_agent") else 0))'''),
    ('''MAX_SWARM_USD. Output caps bound the reply, so this overstates a run that stops early."""''',
     '''not capped: a setup estimated above MAX_SWARM_USD a slice is skipped, since a round already
    in flight cannot be stopped at a cap. Output caps bound the reply, so this overstates a run
    that stops early."""'''),
    ('''            if share is not None and share < PRECHECK_SHARE:''',
     '''            if any(budgets[sl] > MAX_SWARM_USD for sl in SWARM_TRAIN):
                line["skipped"] = f"estimated above ${MAX_SWARM_USD} a slice"
                study.tell(trial, state=TrialState.PRUNED)
                print(json.dumps(line), flush=True)
                log.append(line)
                continue
            if share is not None and share < PRECHECK_SHARE:'''),
])

edit(os.path.join(EV, "test_search.py"), [
    ('''assert abs(s.swarm_estimate(dict(q, repair=2, final_agent=True), "extended_hi", dry) - min(s.MAX_SWARM_USD, 4 * one)) < 1e-12
assert abs(s.swarm_estimate(dict(q, repair=0, final_agent=False), "extended_hi", dry) - min(s.MAX_SWARM_USD, one)) < 1e-12''',
     '''assert abs(s.swarm_estimate(dict(q, repair=2, final_agent=True), "extended_hi", dry) - 4 * one) < 1e-12
assert abs(s.swarm_estimate(dict(q, repair=0, final_agent=False), "extended_hi", dry) - one) < 1e-12
# Not clamped: a setup over MAX_SWARM_USD a slice is skipped, not run on a smaller budget.
assert s.swarm_estimate(dict(q, repair=2, final_agent=True), "extended_hi", {"input_tokens_est": 10**9, "output_cap": 0}) > s.MAX_SWARM_USD'''),
])
print("ok")
