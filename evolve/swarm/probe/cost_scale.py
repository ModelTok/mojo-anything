"""Inputs for a whole-EnergyPlus cost estimate: the chunk index's size and the swarm runs' measured
tokens and cost per function."""
import collections, glob, json, os, statistics

EV = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
idx = json.load(open(os.path.join(EV, "chunks", "energyplus.json")))
by = collections.Counter()
tok = collections.Counter()
for c in idx["chunks"]:
    by[c["kind"]] += 1
    tok[c["kind"]] += c.get("tokens") or 0
print("index:", idx.get("limit"), "units", idx.get("units_parsed"), "errors", idx.get("parse_errors"))
print("chunks by kind:", dict(by))
print("tokens by kind:", dict(tok), "total", sum(tok.values()))
big = sorted((c.get("tokens") or 0 for c in idx["chunks"] if c["kind"] == "function"), reverse=True)
print("function tokens: median", statistics.median(big), "p90", big[len(big) // 10], "max", big[0],
      "over 8k:", sum(t > 8000 for t in big), "over 2k:", sum(t > 2000 for t in big))

rows = []
for f in glob.glob(os.path.join(EV, "swarm-gen[12]", "T*-*", "individual.json")):
    d = json.load(open(f))
    sl = os.path.basename(os.path.dirname(f)).split("-", 1)[1]
    r0 = d["rounds"][0]
    u = r0["usage"]
    n = len(r0["glued"])
    rows.append((sl, d["genome"].get("context"), n, u, r0["cost_usd"], d["kpis"]["cost_usd"]))
for sl in ("extended_hi", "csv_parser"):
    rs = [r for r in rows if r[0] == sl]
    pin = statistics.mean(r[3].get("prompt", 0) / r[2] for r in rs)
    pout = statistics.mean(r[3].get("completion", 0) / r[2] for r in rs)
    c0 = statistics.mean(r[4] / r[2] for r in rs)
    call = statistics.mean(r[5] / r[2] for r in rs)
    print(f"{sl}: {len(rs)} runs, per function round 0: prompt {pin:.0f} tok, completion {pout:.0f} tok, ${c0:.5f}; all rounds ${call:.5f}")
src = {}
for sl in ("extended_hi", "csv_parser"):
    s = json.load(open(os.path.join(EV, "swarm", "slices", sl, "slice.json")))
    names = set(s.get("functions") or [])
    src[sl] = sum(c.get("tokens") or 0 for c in idx["chunks"] if c["name"] in names or c["name"].split("::")[-1] in names)
print("slice source tokens (index match):", src)
