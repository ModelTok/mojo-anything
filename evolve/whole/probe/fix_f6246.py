"""Fix F6246 (VB_SLAT_RADIUS_RATIO) in the store: ObjexxFCL min(a, b) is `a < b ? a : b`, so a NaN C gives
W / 2.001; the stored body kept the NaN (found by F3's wasm fuzz, 3,544 of 10^6 inputs)."""
import json, os

B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".build")
p = os.path.join(B, "bodies.json")
d = json.load(open(p))
e = d["F6246"]
assert e["usr"] == "c:@N@EnergyPlus@N@WindowEquivalentLayer@F@VB_SLAT_RADIUS_RATIO#1d#1d#"
e["body"] = [
    "    if p_C <= 0.0 or p_W <= 0.0:",
    "        return 0.0",
    "    var tmp: Float64 = p_W / 2.001",
    "    var CX: Float64 = p_C if p_C < tmp else tmp",
    "    return 2.0 * p_W * CX / (CX * CX + p_W * p_W / 4.0)",
]
e["run"] = "f3-fix"
tmp = p + ".tmp"
json.dump(d, open(tmp, "w"), indent=1)
os.replace(tmp, p)
print("F6246 fixed")
