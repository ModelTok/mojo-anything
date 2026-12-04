"""F1 step 1: list candidate pure scalar functions that have a stored Mojo body."""
import json, re, sys
B = "evolve/whole/.build/"
idx = json.load(open(B + "skeleton_index.json"))["functions"]
bodies = json.load(open(B + "bodies.json"))
SCALAR = r"(Float64|Float32|Int|Int32|Int64|Bool)"
pat = re.compile(r"^def (\w+)\(((?:\s*(?:var |read )?p_\w+: " + SCALAR + r",?)*)\s*\)( raises)? -> " + SCALAR + r":$")
out = []
for fid, b in bodies.items():
    if b.get("status") != "compiled":
        continue
    m = pat.match(b["decl"].strip())
    if not m:
        continue
    text = "\n".join(b["body"])
    if "pass" == text.strip() or "self" in text or "state" in text.lower():
        continue
    calls = set(re.findall(r"([A-Za-z_][\w\.]*)\(", text)) - {"Float64", "Int", "Bool", "Float32", "Int32", "Int64", "abs", "min", "max"}
    f = idx[fid]
    out.append({"id": fid, "cpp": f["cpp"], "decl": b["decl"], "calls": sorted(calls), "body": f["body"], "lines": len(b["body"])})
json.dump(out, open(sys.argv[1], "w"), indent=1)
for o in out:
    print(o["id"], o["cpp"], o["lines"], o["calls"])
print(len(out), "candidates")
