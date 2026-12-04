import glob, json, os, collections

D = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "swarm-gen1")
for p in sorted(glob.glob(os.path.join(D, "P*"))):
    d = json.load(open(os.path.join(p, "individual.json")))
    g = d.get("genome", {})
    units = d.get("units") or d.get("results") or {}
    print(os.path.basename(p), g.get("model"), "keys:", list(d)[:12])
    errs = collections.Counter()
    for u in (units.values() if isinstance(units, dict) else units):
        if isinstance(u, dict):
            e = str(u.get("error") or u.get("build_error") or u.get("status") or "")[:90]
            errs[e] += 1
    for e, n in errs.most_common(4):
        print("   ", n, e)
