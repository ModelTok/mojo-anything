"""Throwaway recon: candidate connected slices of EnergyPlus for a swarm benchmark."""
import collections, json, os
EV = os.path.dirname(os.path.abspath(__file__))
d = json.load(open(os.path.join(EV, "chunks", "energyplus.json")))
items = d["chunks"] if isinstance(d, dict) and "chunks" in d else d
print(type(d), list(d)[:10] if isinstance(d, dict) else len(d))
fns = [c for c in items if c.get("kind") == "function"]
print(len(fns), "functions; keys:", sorted(fns[0]))
by = {c["name"]: c for c in fns}
files = collections.Counter(c["file"] for c in fns)
def closure(roots):
    seen, todo = set(), list(roots)
    while todo:
        n = todo.pop()
        if n in seen or n not in by:
            continue
        seen.add(n)
        todo += by[n].get("calls") or []
    return seen
rows = []
for f, k in files.items():
    own = [c["name"] for c in fns if c["file"] == f]
    cl = closure(own)
    outside = [n for n in cl if by[n]["file"] != f]
    st = sum(1 for n in cl if by[n].get("state_fields"))
    tok = sum(by[n]["tokens"] for n in cl)
    rows.append((f, len(own), len(cl), len(outside), st, tok))
rows.sort(key=lambda r: r[2])
for r in [r for r in rows if 15 <= r[2] <= 200][:40]:
    print(r)
print("----")
for f in ["Psychrometrics.cc", "Psychrometrics.hh", "ExtendedHeatIndex.cc", "ConvectionCoefficients.cc", "WindowEquivalentLayer.cc", "TARCOGMain.cc", "Fans.cc", "SolarShading.cc", "General.cc", "CurveManager.cc", "FluidProperties.cc", "ScheduleManager.cc"]:
    r = [x for x in rows if x[0] == f]
    own = [c for c in fns if c["file"] == f]
    big = sum(1 for c in own if c.get("parts"))
    print(r, "functions over 8k:", big)
cl = closure([c["name"] for c in fns if c["file"] == "ExtendedHeatIndex.cc"])
print(sorted((by[n]["file"], n, by[n]["tokens"], len(by[n]["state_fields"] or [])) for n in cl))
print("==== closed or nearly closed, little state")
def depth(n, seen=()):
    if n not in by or n in seen: return 0
    return 1 + max([depth(m, seen + (n,)) for m in by[n].get("calls") or [] if m in by] or [0])
cand = [r for r in rows if r[3] <= 3 and r[4] <= 3 and r[5] >= 2500 and r[2] >= 8]
for r in sorted(cand, key=lambda r: -r[5])[:25]:
    own = [c["name"] for c in fns if c["file"] == r[0]]
    callers = sum(1 for n in own if any(m in by for m in by[n].get("calls") or []))
    print(r, "non-leaf:", callers, "depth:", max(depth(n) for n in own))
