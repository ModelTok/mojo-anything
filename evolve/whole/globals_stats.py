"""EnergyPlus globals by kind: constexpr/const vs mutable, and their types."""
import collections, json, os, re

EP = os.path.expanduser("~/github/EnergyPlus")
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build")
tm = json.load(open(os.path.join(B, "typemodel.json")))
g = [v for v in tm["globals"].values() if v["file"].startswith("src/EnergyPlus/")]
const = [v for v in g if v["const"] or "constexpr" in open(os.path.join(EP, v["file"]), errors="replace").read().splitlines()[v["line"] - 1]]
mut = [v for v in g if v not in const]
print("globals", len(g), "const/constexpr", len(const), "mutable", len(mut))
kinds = collections.Counter(re.sub(r"<.*", "<>", v["canonical"].replace("const ", "")) for v in const)
print("const types:", kinds.most_common(12))
print("mutable examples:")
for v in mut[:15]:
    line = open(os.path.join(EP, v["file"]), errors="replace").read().splitlines()[v["line"] - 1].strip()
    print("  ", v["name"], "|", v["canonical"][:60], "|", line[:90])
