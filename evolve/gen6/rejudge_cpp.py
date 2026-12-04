#!/usr/bin/env python3
"""Re-judge generation 6's saved C++ candidates with the fixed judge (contract=off, stamped cache).
Free: no model calls. Prints any unit whose result changed and updates run.json when one did."""
import json, os, subprocess

EV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(EV)
rp = os.path.join(EV, "gen6", "run.json")
doc = json.load(open(rp))
units = json.load(open(os.path.join(EV, "units.json")))
changed = 0
for ind in doc["individuals"]:
    for n, r in ind["results"].items():
        if units[n]["lang"] != "cpp" or r.get("build_error") == "missing from the reply":
            continue
        path = os.path.join(EV, "gen6", ind["id"], n + ".mojo")
        out = subprocess.run(["python3", os.path.join(EV, "eval_cpp.py"), n, path, str(ind["kpis"]["agent_tokens"])],
                             capture_output=True, text=True, cwd=REPO).stdout.strip().splitlines()
        new = json.loads(out[-1])
        if (new.get("compiles"), new.get("passed"), new.get("total")) != (r.get("compiles"), r.get("passed"), r.get("total")):
            changed += 1
            print(ind["id"], n, "was", r.get("passed"), "/", r.get("total"), "now", new.get("passed"), "/", new.get("total"))
            ind["results"][n] = new
print("changed", changed, "of", sum(1 for i in doc["individuals"] for n in i["results"] if units[n]["lang"] == "cpp"))
if changed:
    json.dump(doc, open(rp, "w"), indent=2, ensure_ascii=False)
