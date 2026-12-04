import json, os
E = os.path.expanduser("~/github/mojo-anything/evolve/fill-points")
b, f = (json.load(open(f"{E}/{m}.json")) for m in ("base", "ft"))
P = lambda d, k: {x for x, v in d[k]["status"].items() if v == "pass"}
for k in b:
    print(f"{k:24} base {len(P(b,k)):2} ft {len(P(f,k)):2} either {len(P(b,k)|P(f,k)):2}")
allp = set().union(*(P(d, k) for d in (b, f) for k in b))
print("any model, any setting:", len(allp), "of", len(b["base"]["status"]))
