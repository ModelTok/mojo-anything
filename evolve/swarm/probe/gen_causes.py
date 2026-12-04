import collections, glob, json, os, sys

EV = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
tot = collections.Counter()
fn = collections.Counter()
for f in glob.glob(os.path.join(EV, "swarm-gen[12]", "T*-*", "individual.json")):
    k = json.load(open(f))["kpis"]
    for name, cause in (k.get("failures_by_cause") or {}).items():
        tot[cause] += 1
        fn[(name, cause)] += 1
print(dict(tot))
for (n, c), v in fn.most_common(30):
    print(v, c, n)
