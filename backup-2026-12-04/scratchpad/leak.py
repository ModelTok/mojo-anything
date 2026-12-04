import json, os
E = os.path.expanduser("~/github/mojo-anything/evolve")
ho = set(json.load(open(f"{E}/whole/.build/sft/heldout_ids.json")))
ho = set(ho if not isinstance(ho, dict) else ho)
tr = set()
for l in open(f"{E}/whole/.build/sft/ep_fill_all.jsonl"):
    m = json.loads(l)["meta"]; tr.add(m["id"])
pts = {m: json.load(open(f"{E}/fill-points/{m}.json")) for m in ("base", "ft", "epfill")}
s0 = pts["epfill"]["base"]
print("keys of a setup:", list(s0)[:8])
print("rows", sum(1 for _ in open(f"{E}/whole/.build/sft/ep_fill_all.jsonl")), "train ids", len(tr))
fns = list(s0["status"]); print("functions field:", s0["functions"])
print("68:", len(fns), "in heldout", len(set(fns) & ho), "in training", len(set(fns) & tr), "neither", len(set(fns) - ho - tr))
groups = {"in training": set(fns) & tr, "not in training": set(fns) - tr}
for setup in pts["epfill"]:
    row = [setup]
    for g, ids in groups.items():
        row.append(g + ": " + " ".join(f"{m} {sum(pts[m][setup]['status'].get(k) == 'pass' for k in ids)}" for m in ("base", "ft", "epfill")) + f" /{len(ids)}")
    print(" | ".join(row))
