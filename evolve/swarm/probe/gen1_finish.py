import glob, json, os, collections

D = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "swarm-gen1")
for p in sorted(glob.glob(os.path.join(D, "P*"))):
    d = json.load(open(os.path.join(p, "individual.json")))
    fin = collections.Counter()
    toks = []
    for r in d.get("runs", []):
        if isinstance(r, dict):
            fin[str(r.get("finish") or r.get("finish_reason"))] += 1
            toks.append(r.get("completion_tokens") or r.get("output_tokens"))
    g = d["genome"]
    print(os.path.basename(p), g.get("model"), "mode", g.get("mode"), "max_tokens", g.get("max_tokens"),
          dict(fin), "out tokens", toks[:10])
    if not fin:
        print("   runs[0] keys:", list(d["runs"][0]) if d.get("runs") else None)
