"""The bodies a fill run accepted, as replay.py --bodies wants them.
    python3 evolve/whole/run_bodies.py <run>/result.json <out.json>
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
idx = json.load(open(os.path.join(HERE, ".build", "skeleton_index.json")))["functions"]
res = json.load(open(sys.argv[1]))
out = {k: {"body": res["bodies"][k], "usr": idx[k]["usr"], "decl": idx[k]["decl"], "status": "compiled"} for k in res["compiled"]}
json.dump(out, open(sys.argv[2], "w"), indent=1)
print(len(out))
