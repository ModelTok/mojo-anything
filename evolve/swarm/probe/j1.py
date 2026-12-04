import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import judge
r = judge.judge("extended_hi", {"EnergyPlus::ExtendedHI::pvstar": "def pvstar(oops:\n    return\n"}, isolated_too=False)
print(r["swapped"], {k: v[:300] for k, v in r["build_errors"].items()})
