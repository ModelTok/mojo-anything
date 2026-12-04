"""How much of EnergyPlus could be checked per function without serialising EnergyPlusData:
functions that touch no state fields, and how the call graph layers into waves."""
import collections, json, os

EV = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
idx = json.load(open(os.path.join(EV, "chunks", "energyplus.json")))
fns = {c["name"]: c for c in idx["chunks"] if c["kind"] == "function"}
print("chunk keys:", sorted(next(iter(fns.values())).keys()))
stateless = [c for c in fns.values() if not c.get("state_fields")]
print(f"functions {len(fns)}; touching no state field {len(stateless)} "
      f"({sum(c['tokens'] for c in stateless)} of {sum(c['tokens'] for c in fns.values())} tokens)")
# waves: a function's wave is 1 + the max wave of its callees inside EnergyPlus (cycles collapsed)
calls = {n: [k for k in c.get("calls", []) if k in fns and k != n] for n, c in fns.items()}
index, low, stack, on, comp, sccs = {}, {}, [], set(), {}, []
import sys
sys.setrecursionlimit(100000)
counter = [0]
def strong(v):
    index[v] = low[v] = counter[0]; counter[0] += 1; stack.append(v); on.add(v)
    for w in calls[v]:
        if w not in index:
            strong(w); low[v] = min(low[v], low[w])
        elif w in on:
            low[v] = min(low[v], index[w])
    if low[v] == index[v]:
        s = []
        while True:
            w = stack.pop(); on.discard(w); comp[w] = len(sccs); s.append(w)
            if w == v:
                break
        sccs.append(s)
for v in calls:
    if v not in index:
        strong(v)
wave = {}
for i, s in enumerate(sccs):  # Tarjan emits SCCs callees-first
    deps = {comp[w] for v in s for w in calls[v] if comp[w] != i}
    wave[i] = 1 + max((wave[d] for d in deps), default=-1)
sizes = collections.Counter(len(s) for s in sccs)
print("SCCs:", len(sccs), "largest:", max(len(s) for s in sccs), "cycles (size>1):", sum(n for k, n in sizes.items() if k > 1))
w = collections.Counter(wave[comp[v]] for v in fns)
print("waves:", max(w) + 1, "functions per wave (first 12):", [w[i] for i in range(min(12, max(w) + 1))])
big = max(sccs, key=len)
print("largest cycle sample:", [n.split("::")[-1] for n in big[:12]])
