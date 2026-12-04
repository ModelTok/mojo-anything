"""Turn compiler errors of the instrumented build into overrides.json entries (then re-run gen.py).

Errors in a generated unit rec_gNN.cc: the failing parameter / `this` / result / record field is
encoded as {"$opaque": type} instead. Errors in a rewritten EnergyPlus file: the function whose body
holds the error line is left uninstrumented ("skip"), or, when the error is in the result lambda's
return type, its result is not captured ("noret"). Every entry added is printed.
"""
import json, os, re
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(os.path.dirname(HERE), ".build")
TREE = os.path.expanduser("~/github/ep-rec/tree")
ORIG = os.path.expanduser("~/github/ep-rec/orig")
ovp = os.path.join(HERE, "overrides.json")
ov = json.load(open(ovp)) if os.path.exists(ovp) else {}
for k in ("skip", "noret", "opaque_this", "opaque_fields", "skip_records"):
    ov.setdefault(k, [])
ov.setdefault("opaque_params", {})

log = open(os.path.expanduser("~/github/ep-rec/build.log"), errors="replace").read()
log = re.sub(r"\x1b\[[0-9;]*[mK]", "", log)
errs = set(re.findall(r"^(/[^:\n]+):(\d+):\d+: error: (.*)$", log, re.M))
# "required from here" lines locate template errors inside the generated units too
errs |= {(f, l, "required") for f, l in re.findall(r"^(/[^:\n]+/rec/rec_g\d+\.cc):(\d+):\d+:   required from here", log, re.M)}

bodies = json.load(open(os.path.join(BUILD, "rec", "bodies.json")))
by_file = defaultdict(list)
for fid, b in bodies.items():
    src = open(os.path.join(ORIG, b["file"]), "rb").read()
    l0 = src.count(b"\n", 0, b["open"]) + 1
    l1 = src.count(b"\n", 0, b["close"]) + 1
    by_file[b["file"]].append((l0, l1, fid))

added = []
shard_lines = {}
for path, line, msg in sorted(errs):
    line = int(line)
    rel = os.path.relpath(path, TREE)
    m = re.search(r"rec/rec_g\d+\.cc$", rel)
    if m:
        if path not in shard_lines:
            shard_lines[path] = open(path).read().split("\n")
        L = shard_lines[path]
        text = L[line - 1]
        i = line - 1
        while i >= 0 and not L[i].startswith("void "):
            i -= 1
        head = L[i]
        fm = re.match(r"void (F\d+)\(", head)
        rm = re.match(r"void enc_rec\(W &w, const (.*) &v\)", head)
        if fm:
            fid = fm.group(1)
            pm = re.search(r"a\[(\d+)\]", text)
            if "case 0:" in text:
                if fid not in ov["opaque_this"]:
                    ov["opaque_this"].append(fid); added.append(("opaque_this", fid))
            elif "case 2:" in text:
                if fid not in ov["noret"]:
                    ov["noret"].append(fid); added.append(("noret", fid))
            elif pm:
                lst = ov["opaque_params"].setdefault(fid, [])
                if int(pm.group(1)) not in lst:
                    lst.append(int(pm.group(1))); added.append(("opaque_param", fid, pm.group(1)))
            else:
                print("unplaced", rel, line, text)
        elif rm:
            fld = re.search(r"\)?\.(\w+)\);\s*$", text)
            if fld:
                key = f"{rm.group(1)}::{fld.group(1)}"
                if key not in ov["opaque_fields"]:
                    ov["opaque_fields"].append(key); added.append(("opaque_field", key))
            else:
                if rm.group(1) not in ov["skip_records"]:
                    ov["skip_records"].append(rm.group(1)); added.append(("skip_record", rm.group(1)))
        else:
            print("unplaced", rel, line, text[:150])
        continue
    cands = [(l0, l1, fid) for l0, l1, fid in by_file.get(rel, []) if l0 <= line <= l1]
    if not cands:
        if "rec/" not in rel:
            print("unplaced", rel, line, msg[:120])
        continue
    l0, l1, fid = max(cands)  # innermost
    key = "noret" if ("lambda" in msg or "return" in msg) and "non-literal" not in msg else "skip"
    if fid not in ov[key]:
        ov[key].append(fid); added.append((key, fid, rel, line, msg[:80]))

json.dump(ov, open(ovp, "w"), indent=1, sort_keys=True)
for a in added:
    print(*a)
print(len(added), "entries added")
