"""Type model by origin: declarations per top folder, inheritance and virtual use, templates."""
import collections, json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build")
tm = json.load(open(os.path.join(OUT, "typemodel.json")))


def root(f):
    p = f.split("/")
    return "/".join(p[:2]) if p[0] in ("third_party", "src", "tst") else p[0]


for kind in ("records", "enums", "globals", "functions"):
    c = collections.Counter(root(v["file"]) for v in tm[kind].values())
    print(kind, dict(c.most_common(12)))
ep = {u: r for u, r in tm["records"].items() if r["file"].startswith("src/EnergyPlus")}
derived = [r for r in ep.values() if r["bases"]]
print("EnergyPlus records", len(ep), "with bases", len(derived), "class templates",
      sum(r["kind"] == "CLASS_TEMPLATE" for r in ep.values()), "abstract", sum(r["abstract"] for r in ep.values()))
bases = collections.Counter(b["type"] for r in derived for b in r["bases"])
print("most derived-from:", bases.most_common(15))
fns = {u: f for u, f in tm["functions"].items() if f["file"].startswith("src/EnergyPlus")}
print("EnergyPlus functions", len(fns), "defined", sum(bool(f.get("definition")) for f in fns.values()),
      "virtual", sum(bool(f.get("virtual")) for f in fns.values()), "templates",
      sum(f["kind"] == "FUNCTION_TEMPLATE" for f in fns.values()))
ftypes = collections.Counter()
for r in ep.values():
    for fl in r["fields"]:
        c = fl["canonical"]
        key = ("Array1D" if "Array1D<" in c else "Array2D" if "Array2D<" in c else "Array3+D" if "Array3D<" in c or "Array4D<" in c
               else "EPVector" if "EPVector<" in c else "vector" if "std::vector<" in c else "string" if "basic_string" in c
               else "unique_ptr" if "unique_ptr<" in c else "shared_ptr" if "shared_ptr<" in c else "pointer" if c.endswith("*")
               else "map" if "map<" in c else "function" if "std::function<" in c else "array" if "std::array<" in c
               else "optional" if "optional<" in c else "scalar" if c in ("double", "int", "bool", "float", "long", "unsigned int", "unsigned long", "char") else "other")
        ftypes[key] += 1
print("EnergyPlus field types:", ftypes.most_common())
st = next((r for r in tm["records"].values() if r["name"] == "EnergyPlus::EnergyPlusData"), None)
print("EnergyPlusData fields:", len(st["fields"]) if st else None)
