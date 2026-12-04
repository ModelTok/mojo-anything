import os

D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def edit(p, pairs):
    p = os.path.join(D, p)
    s = open(p, encoding="utf-8").read()
    for a, b in pairs:
        assert s.count(a) == 1, (p, a[:80])
        s = s.replace(a, b)
    open(p, "w", encoding="utf-8", newline="\n").write(s)


edit("swarm.py", [
    # 8: column-0 comments and docstring lines stay in the def
    ('''    out, cur, pending = [], None, []
    for line in text.splitlines():
        if line and not line[0].isspace() and not (cur is not None and line[0] in ")]"):  # a signature's closing line''',
     '''    out, cur, pending, in_str = [], None, [], False
    for line in text.splitlines():
        inside = cur is not None and (in_str or line[:1] in (")", "]", "#"))  # a string, a signature's end, a comment
        if line.count('"""') % 2:
            in_str = not in_str
        if line and not line[0].isspace() and not inside:'''),
    # 5: a failed call is recorded, not fatal; 4: a round is refused when it may pass the budget
    ('''    def one(key, text, cap):
        start = time.time()
        reply, usage, finish = api_run.call(o.model, o.effort, text, None, dict(o.s, max_tokens=cap), (), system)''',
     '''    def one(key, text, cap):
        start = time.time()
        try:
            reply, usage, finish = api_run.call(o.model, o.effort, text, None, dict(o.s, max_tokens=cap), (), system)
        except BaseException as e:  # api_run.call exits on an HTTP error; one failed call must not end the run
            reply, usage, finish = "", dict(prompt=0, completion=0, cached=0, cache_write=0, reasoning=0, cost_usd=0.0), \\
                f"call failed: {type(e).__name__}: {str(e)[:300]}"'''),
    ('''    if not jobs:
        return replies
    if ledger.spent() >= o.budget_usd:
        return None''',
     '''    if not jobs:
        return replies
    # A round is up to len(jobs) calls in flight at once, so it is refused unless its whole
    # estimate (input at list price, every output cap) still fits the budget.
    if ledger.spent() + round_estimate(o, system, jobs) > o.budget_usd:
        return None'''),
    ('''def failing_of(res):''',
     '''def round_estimate(o, system, jobs):
    info = api_run.model_info(o.model) or {}
    pin, pout = (float((info.get("pricing") or {}).get(k) or 0) for k in ("prompt", "completion"))
    return sum((src_tokens(system) + src_tokens(t)) * pin + cap * pout for t, cap in jobs.values())


def failing_of(res):'''),
    # 6: one marker per chunk, overloads apart
    ('''def final_brief(S, module, res, failing, R):
    parts = [f"This Mojo module ports a C++ module function by function; {len(failing)} functions still fail. Fix "
             f"them. Reply with each function you change preceded by its own marker line, exactly "
             f"`{MARK}<name>` (a method as `<Struct>.<name>`), then its whole `def` unindented; nothing else.",
             "Module:\\n" + module]
    for fid in failing:
        parts.append(f"{MARK}{S.fns[fid]['mojo_name'].split('~')[0]}\\n" + errors_of(S, fid, res) +''',
     '''def final_targets(S, failing):
    """The final agent's marker per failing chunk: its Mojo name, with ~k for an overload."""
    return {S.fns[f]["mojo_name"]: f for f in failing}


def final_brief(S, module, res, failing, R):
    parts = [f"This Mojo module ports a C++ module function by function; {len(failing)} functions still fail. Fix "
             f"them. Reply with each function you change preceded by the marker line given for it below, exactly "
             f"`{MARK}<name>` (an overload keeps its ~k), then its whole `def` unindented; nothing else.",
             "Module:\\n" + module]
    for fid in failing:
        parts.append(f"{MARK}{S.fns[fid]['mojo_name']}\\n" + errors_of(S, fid, res) +'''),
    ('''            by_name = {S.fns[f]["mojo_name"].split("~")[0]: f for f in failing}
            for name, body in split_final(R.real(replies["final"])).items():
                if name in by_name:
                    take(by_name[name], body)''',
     '''            by_name = final_targets(S, failing)
            for name, body in split_final(R.real(replies["final"])).items():
                if name in by_name:
                    take(by_name[name], body, keep=True)'''),
    # 7: a repair or final reply without a def keeps the code it was sent
    ('''    def take(fid, reply):
        seen[fid] = reply
        got = extract(S, fid, R.real(reply))
        if got is not None:
            files[fid] = got
        else:
            files.pop(fid, None)''',
     '''    def take(fid, reply, keep=False):
        """keep: a repair or final reply with no def leaves the chunk it was asked to fix."""
        seen[fid] = reply
        got = extract(S, fid, R.real(reply))
        if got is not None:
            files[fid] = got
        elif not keep:
            files.pop(fid, None)'''),
    ('''        for f, rep in replies.items():
            take(f, rep)
        res = judge_round(f"repair{k}", before)''',
     '''        for f, rep in replies.items():
            take(f, rep, keep=True)
        res = judge_round(f"repair{k}", before)'''),
])

edit("test_swarm.py", [
    ('''            return code.replace("return", "retrun", 1)''', '''            return code.replace("return 0.0", "retrun 0.0", 1)'''),
])
print("ok")
