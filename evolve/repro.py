#!/usr/bin/env python3
"""Replay a recorded run's exact prompt (system and user text from its run.json) and judge it again.

Usage: evolve/repro.py <gen> <id> <times>
Writes evolve/repro/<gen>-<id>-<k>/ and prints one JSON line per replay. The pack files of the
time do not matter: the system prompt is taken as it was sent.
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv, args = sys.argv[:1], sys.argv[1:]
import api_run  # noqa: E402

EV = os.path.dirname(os.path.abspath(__file__))
gen, rid, times = int(args[0]), args[1], int(args[2])
ind = next(i for i in json.load(open(os.path.join(EV, f"gen{gen}", "run.json")))["individuals"] if i["id"] == rid)
g = ind["genome"]
units = ind["unit"].split("+")
system = ind["brief"]["system"]
user = ind["brief"]["user"]
assert len(user) == 1 and isinstance(system, str), "only single-call runs are replayed"
src = ind["kpis"].get("source_tokens") or ind["kpis"]["rust_tokens"]
for k in range(1, times + 1):
    s = {"max_tokens": g.get("max_tokens")}
    text, usage, finish = api_run.call(g["model"], g.get("effort"), user[0], None, s, units, system)
    out = os.path.join(EV, "repro", f"{gen}-{rid}-{k}")
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, "reply.txt"), "w").write(text)
    files = api_run.split_files(text, units)
    tokens = usage["prompt"] + usage["completion"]
    res = {}
    for n in units:
        path = os.path.join(out, f"{n}.mojo")
        open(path, "w").write(api_run.clean(files.get(n, "")))
        res[n] = api_run.judge(n, path, tokens)
    ok = all(r.get("compiles") and r.get("passed") == r.get("total") for r in res.values())
    code = sum(r.get("code_tokens", 0) for r in res.values())
    print(json.dumps(dict(replay=f"{rid}#{k}", model=g["model"], ok=ok, tokens=tokens, cost=usage["cost_usd"],
                          efficiency=round(100 * src / tokens, 2), length=round(code / src, 3), finish=finish,
                          results={n: (r.get("passed"), r.get("total"), (r.get("build_error") or "")[:120]) for n, r in res.items()})), flush=True)
