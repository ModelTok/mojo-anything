import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import record as R
ci = R.ci
src = os.path.join(R.EP, "src/EnergyPlus/General.cc")
tu = ci.Index.create().parse(src, args=["-std=c++20", "-resource-dir", R.RESOURCE, f"-I{os.path.join(R.EP, 'src')}"] + [f"-I{t}" for t in R.THIRD])
print([str(d) for d in tu.diagnostics][:5])
for c in R.walk(tu.cursor):
    if c.spelling == "SolveRoot":
        print(c.kind, R.qualified(c), c.is_definition(), c.location)
