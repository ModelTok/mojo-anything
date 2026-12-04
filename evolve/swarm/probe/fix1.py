import os

D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def edit(p, pairs):
    p = os.path.join(D, p)
    s = open(p, encoding="utf-8").read()
    for a, b in pairs:
        assert s.count(a) == 1, (p, a[:80])
        s = s.replace(a, b)
    open(p, "w", encoding="utf-8", newline="\n").write(s)


edit("contract.py", [
    ('''    imports, blocks, spans = list(header), [], {}
    for c in fns:
        imp, body = split_imports(bodies.get(c["id"]) or stub(c))
        imports += imp
        c["_text"] = body''',
     '''    imports, blocks, spans = list(header), [], {}
    text = {}  # never written into `chunks`: the judge assembles one Slice's chunks from many threads
    for c in fns:
        imp, body = split_imports(bodies.get(c["id"]) or stub(c))
        imports += imp
        text[c["id"]] = body'''),
    ('''for l in f["_text"].rstrip(''', '''for l in text[f["id"]].rstrip('''),
    ('''        add(f["_text"], f["id"])
        out.append("")
    for c in fns:
        c.pop("_text", None)
''', '''        add(text[f["id"]], f["id"])
        out.append("")
'''),
])

edit("judge.py", [
    ('''def agree(S, fn, case, got):
    """None when the port's run agrees with the recorded case, else what differs."""
    if got is None or got.get("driver_error"):
        return "crashed, hung or could not run"
    if case["raised"] is not None:''',
     '''# Raises that are the judge's own, never the port's answer to a raising case: a contract stub, a
# replay stub asked a call it has no record of, a Mojo panic (pitfalls: an unported stub matched
# every thrown case).
NOT_AN_ANSWER = ("not ported: ", "replay: no recorded call", "panic in ")


def agree(S, fn, case, got):
    """None when the port's run agrees with the recorded case, else what differs. Numbers inside
    JSON values compare by kind too (nlohmann keeps 1 and 1.0 apart); typed Float64 and Int do not."""
    if got is None or got.get("driver_error"):
        return "crashed, hung or could not run"
    if got["raised"] is not None and str(got["raised"]).startswith(NOT_AN_ANSWER):
        return f"raised: {got['raised']}"
    if case["raised"] is not None:'''),
    ('''    if fn["ret"] and not eqv(S.resolve(case["out"]), got["out"]):''',
     '''    if fn["ret"] and not eqv(S.resolve(case["out"]), got["out"], fn["ret"] == "Value"):'''),
    ('''p["kind"] == "value" and not eqv(S.resolve(a), got["args_after"][i]):''',
     '''p["kind"] == "value" and not eqv(S.resolve(a), got["args_after"][i], p.get("type") == "Value"):'''),
    ('''        if k in dict(S.structs.get(fn["owner"], [])) and not eqv(S.resolve(want), have):''',
     '''        fields = dict(S.structs.get(fn["owner"], []))
        if k in fields and not eqv(S.resolve(want), have, fields[k] == "Value"):'''),
    ('''        if k in S.state and not eqv(want, (got.get("state_after") or {}).get(k)):''',
     '''        if k in S.state and not eqv(S.resolve(want), (got.get("state_after") or {}).get(k)):'''),
    ('''def eqv(a, b):''', '''def eqv(a, b, strict=False):'''),
    ('''        if not (num(a) and num(b)):
            return False
        a, b = float(a), float(b)''',
     '''        if not (num(a) and num(b)) or (strict and isinstance(a, float) != isinstance(b, float)):
            return False
        a, b = float(a), float(b)'''),
    ('''all(eqv(x, y) for x, y in zip(a, b))''', '''all(eqv(x, y, strict) for x, y in zip(a, b))'''),
    ('''all(eqv(a[k], b[k]) for k in a)''', '''all(eqv(a[k], b[k], strict) for k in a)'''),
])
print("ok")
