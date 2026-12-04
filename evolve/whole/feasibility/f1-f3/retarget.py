"""Retarget Mojo's x86-64 IR to wasm64, as src/harness_mojo_wasm.rs `retarget` does: refuse x86
intrinsics and inline asm, swap datalayout and triple, drop target-cpu/target-features attributes.
Refuses the special float constants clang 22 cannot read instead of rewriting them (none of the
20 functions has one). Use: python3 retarget.py in.ll out.ll
"""
import re, sys
ir = open(sys.argv[1]).read()
assert "@llvm.x86." not in ir and " asm " not in ir, "x86 intrinsic or inline asm"
# A double written `f0x<16 hex digits>` is the same bits as the old form `0x<16 hex digits>`
# (src/harness_mojo_wasm.rs, special_floats); only doubles are rewritten here.
ir = re.sub(r"\bdouble f0x([0-9A-Fa-f]{16})\b", r"double 0x\1", ir)
bad = re.search(r"\b(double|float) ([+-]?(qnan|inf|snan|nan\()|f0x)", ir)
assert not bad, f"special float constant {bad.group(0)}"
out = []
for line in ir.splitlines():
    if line.startswith("target datalayout"):
        line = 'target datalayout = "e-m:e-p:64:64-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20"'
    elif line.startswith("target triple"):
        assert '"x86_64' in line
        line = 'target triple = "wasm64-unknown-unknown"'
    elif line.startswith("attributes #"):
        line = re.sub(r'"target-(cpu|features)"="[^"]*"', "", line)
        if re.search(r"\{\s*\}$", line):
            line = re.sub(r"\{\s*\}$", "{ nounwind }", line)
    out.append(line)
open(sys.argv[2], "w").write("\n".join(out) + "\n")
