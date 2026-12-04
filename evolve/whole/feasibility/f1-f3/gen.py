"""F1: write each function as a standalone .cpp and .mojo (original and +->- mutant).

Checks that every C++ body line occurs (whitespace-normalised) in the EnergyPlus source extent,
and takes the Mojo body verbatim from bodies.json.
Use: python3 gen.py <outdir>
"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from funcs import FUNCS

B = "evolve/whole/.build/"
idx = json.load(open(B + "skeleton_index.json"))["functions"]
bodies = json.load(open(B + "bodies.json"))
out = sys.argv[1]
for d in ("cpp", "mojo"):
    os.makedirs(f"{out}/{d}", exist_ok=True)

CPP_PRELUDE = """// Standalone extract (no headers, so the same file builds for x86-64 and wasm).
using Real64 = double;
extern "C" double pow(double, double);
extern "C" double exp(double);
namespace Constant { constexpr Real64 Gravity = 9.807; } // DataGlobalConstants.hh:589
namespace std {
inline double abs(double x) { return __builtin_fabs(x); } // libstdc++ std::abs(double)
using ::pow; using ::exp;
template <class T> constexpr const T &max(const T &a, const T &b) { return (a < b) ? b : a; }
template <class T> constexpr const T &min(const T &a, const T &b) { return (b < a) ? b : a; }
// libstdc++: return std::min(std::max(__val, __lo), __hi)
template <class T> constexpr const T &clamp(const T &v, const T &lo, const T &hi) { return std::min(std::max(v, lo), hi); }
}
inline double min(double const a, double const b) { return (a < b ? a : b); } // ObjexxFCL Fmath.hh:53
inline double sign(double const x, double const y) { return (y >= 0.0 ? std::abs(x) : -std::abs(x)); } // Fmath.hh:219
"""

MOJO_PRELUDE = """from std.ffi import external_call

comptime Constant__Gravity: Float64 = Float64(9.807)

# libm goes to the C library on both sides, so the IR holds the same external calls.
def libm_pow(x: Float64, y: Float64) -> Float64:
    return external_call["pow", Float64](x, y)

def libm_exp(x: Float64) -> Float64:
    return external_call["exp", Float64](x)

def libm_fabs(x: Float64) -> Float64:
    return abs(x)
"""

norm = lambda s: re.sub(r"\s+", "", s).replace("Real64", "double")
report = []
for fid, name, params, ret, body, cmut, mmut in FUNCS:
    f = idx[fid]
    src = open("/home/bart/github/EnergyPlus/" + f["body"]["file"]).read().splitlines()
    ext = norm("\n".join(src[f["body"]["start"] - 1:f["body"]["end"]]))
    for line in body.split("\n"):
        assert norm(line) in ext, (fid, line)
    b = bodies[fid]
    decl = b["decl"].strip()
    m = re.match(r"def \w+\((.*)\)( raises)? -> (\w+):$", decl)
    mparams, raises, mret = m.group(1), m.group(2), m.group(3)
    mparams = mparams.replace("var ", "")
    mbody = "\n".join(b["body"])
    for tag, cm, mm in (("orig", None, None), ("mut", cmut, mmut)):
        cb, mb = body, mbody
        if cm:
            assert cb.count(cm[0]) == 1 and mb.count(mm[0]) == 1, (fid, cm, mm)
            cb, mb = cb.replace(*cm), mb.replace(*mm)
        open(f"{out}/cpp/{name}.{tag}.cpp", "w").write(
            CPP_PRELUDE + f'\nextern "C" {ret} ep_{name}({params})\n{{\n {cb}\n}}\n')
        # `raises` dropped: a C ABI export cannot raise, and no body raises (checked by the build).
        open(f"{out}/mojo/{name}.{tag}.mojo", "w").write(
            MOJO_PRELUDE + f'\n@export\ndef ep_{name}({mparams}) abi("C") -> {mret}:\n{mb}\n')
    report.append({"id": fid, "name": name, "cpp": f["cpp"], "decl": decl, "raises": bool(raises),
                   "nargs": params.count("double"), "ret": ret})
json.dump(report, open(f"{out}/funcs.json", "w"), indent=1)
print(len(report), "functions written")
