"""Coverage of the recorded cases: writes .build/rec/coverage.json and prints a summary.

Counts over .build/rec/cases/*.jsonl against the skeleton (6,673 functions) and the instrumented
set (.build/rec/instrumented.json): functions with at least one case, with at least one full
(not too_big) case, cases, too_big, disk size, and the instrumented functions never reached.
"""
import glob, json, os, re
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(os.path.dirname(HERE), ".build")
sk = json.load(open(os.path.join(B, "skeleton_index.json")))["functions"]
inst = json.load(open(os.path.join(B, "rec", "instrumented.json")))
summary = json.load(open(os.path.join(B, "rec", "summary.json")))
cases, full, big, err, size = Counter(), Counter(), Counter(), Counter(), 0
for p in glob.glob(os.path.join(B, "rec", "cases", "*.jsonl")):
    fid = os.path.basename(p)[:-6]
    size += os.path.getsize(p)
    with open(p, "rb") as f:
        for line in f:
            cases[fid] += 1
            head = line[:300]
            if b'"too_big":' in head and b'"this_before"' not in head:
                big[fid] += 1
            elif b'"rec_error":' in head and b'"this_before"' not in head:
                err[fid] += 1
            else:
                full[fid] += 1
never = sorted((f for f in inst if f not in cases), key=lambda x: int(x[1:]))
mod = lambda f: re.sub(r"::[^:]*$", "", sk[f]["cpp"]).replace("EnergyPlus::", "")
out = {
    "skeleton_functions": len(sk),
    "instrumented": len(inst),
    "functions_with_cases": len(cases),
    "functions_with_full_cases": len(full),
    "functions_only_too_big": sum(1 for f in cases if f not in full),
    "cases": sum(cases.values()),
    "too_big": sum(big.values()),
    "rec_error": sum(err.values()),
    "disk_bytes": size,
    "runs": summary.get("runs", {}),
    "never_reached": len(never),
    "never_reached_by_module": Counter(mod(f) for f in never).most_common(),
    "never_reached_ids": never,
    "not_instrumented": sorted((f for f in sk if f not in inst), key=lambda x: int(x[1:])),
}
json.dump(out, open(os.path.join(B, "rec", "coverage.json"), "w"), indent=1)
for k in ("skeleton_functions", "instrumented", "functions_with_cases", "functions_with_full_cases",
          "functions_only_too_big", "cases", "too_big", "rec_error", "disk_bytes", "never_reached"):
    print(f"{k}: {out[k]}")
for name, r in out["runs"].items():
    print(name, {k: r.get(k) for k in ("seconds_base", "seconds_rec", "outputs", "outputs_identical_raw", "records_deterministic", "record_bytes")})
print("never reached, top modules:", out["never_reached_by_module"][:12])
