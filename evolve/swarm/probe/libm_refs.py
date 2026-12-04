"""One-off: route the reference ports' pow and exp through the C library, as the C++ does."""
import glob, re

HEAD = "from std.ffi import external_call\n"
SAFETY = "    # SAFETY: pow and exp of the C library, as the C++ calls; they take and return doubles only.\n"
for p in glob.glob("evolve/swarm/slices/extended_hi/ref/*.mojo"):
    t = open(p).read()
    n = t
    n = re.sub(r"\(([\w.]+) \*\* Float64\(([\d.]+)\)\)", r'external_call["pow", Float64](\1, Float64(\2))', n)
    n = re.sub(r"\(\(T / Ttrip\) \*\* \(([^)]*)\) / rgasv\)\)", r'external_call["pow", Float64](T / Ttrip, (\1) / rgasv)', n)
    n = n.replace("from std.math import exp\n", "")
    n = re.sub(r"\bexp\(", 'external_call["exp", Float64](', n)
    if n != t:
        n = HEAD + ("\n" if not n.startswith("from") else "") + n
        n = re.sub(r"(\ndef [^\n]*:\n)", lambda m: m.group(1) + SAFETY, n, count=1)
        open(p, "w").write(n)
        print("updated", p.split("/")[-1], n.count("external_call[") , "calls")
