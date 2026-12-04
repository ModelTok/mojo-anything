import collections, glob, json, os, re

EV = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SW = os.path.join(EV, "swarm")
static = set()
for sl in ("extended_hi", "csv_parser"):
    t = open(os.path.join(SW, "slices", sl, "contract.mojo"), encoding="utf-8").read()
    static |= set(re.findall(r"@staticmethod\s*\n\s*def (\w+)", t))
both = collections.Counter()
for f in glob.glob(os.path.join(EV, "swarm-gen[12]", "T*-*", "individual.json")):
    d = json.load(open(f))
    for name, cause in (d["kpis"].get("failures_by_cause") or {}).items():
        short = name.split("::")[-1].split("~")[0]
        both[(cause, short in static)] += 1
    # does any build-failing static chunk carry the decorator?
    for p in glob.glob(os.path.join(os.path.dirname(f), "chunks", "*.mojo")):
        s = open(p, encoding="utf-8").read()
        m = re.search(r"^def (\w+)", s, re.M)
        if m and m.group(1) in static and "@staticmethod" in s:
            both[("chunk_has_decorator", True)] += 1
print("static methods in contracts:", sorted(static))
print(dict(both))
