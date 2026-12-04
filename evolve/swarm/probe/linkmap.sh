#!/usr/bin/env bash
# What the energyplus program links, read from the existing build's build.ninja (no rebuild).
B=~/github/EnergyPlus/build
ls -la $B/Products/energyplus* 2>/dev/null
python3 - "$B" <<'PY'
import re, sys, os
b = sys.argv[1]
text = open(os.path.join(b, "build.ninja"), encoding="utf-8", errors="replace").read()
# ninja: "build Products/energyplus: CXX_EXECUTABLE_LINKER__... <inputs> || <order-only>\n  LINK_LIBRARIES = ..."
for m in re.finditer(r"^build (Products/(?:energyplus|libenergyplusapi\.so[^:]*)): (\S+)(.*?)\n((?:  .*\n)+)", text, re.M):
    target, rule, ins, vars_ = m.groups()
    ins = ins.split("||")[0].split()
    libs = re.findall(r"LINK_LIBRARIES = (.*)", vars_)
    print("==", target, rule, "inputs:", len(ins))
    for i in ins:
        print("   in ", i)
    for l in (libs[0].split() if libs else []):
        print("   lib", l)
PY
