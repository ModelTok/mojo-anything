"""Offline: run fill.lint over the stored bodies; print the trimmed context of one function."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fill
idx = json.load(open(os.path.join(fill.B, "skeleton_index.json")))
st = json.load(open(os.path.join(fill.B, "bodies.json")))
by_usr = {f["usr"]: k for k, f in idx["functions"].items()}
flag = [k for k, v in st.items() if fill.lint(v["body"], fill.cpp_text(idx["functions"][by_usr[v["usr"]]]))]
print(f"{len(flag)} of {len(st)} stored bodies fail the lint: {flag[:10]}")
if "--drop" in sys.argv:
    for k in flag:
        st.pop(k)
    import store as store_mod
    store_mod.update(remove=flag, why="lint drops")
    print("dropped; store now", len(st))
if len(sys.argv) > 1 and sys.argv[1].startswith("F"):
    by_short = {}
    for f in idx["functions"].values():
        by_short.setdefault(f["cpp"].split("::")[-1], []).append(f)
    f = idx["functions"][sys.argv[1]]
    print(fill.context_trim(f, fill.cpp_text(f), idx, by_short))
