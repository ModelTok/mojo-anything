"""F1 check: is each (C++, Mojo) IR pair comparable?

Comparable = same scalar signature (types, ignoring parameter attributes; zeroext on an i1 result
noted), no hidden arguments, no fast-math flags, no x86 intrinsics or inline asm, and every
external call is one both sides could share (llvm.* intrinsics or libm pow/exp).
Use: python3 f1_check.py <workdir>
"""
import json, re, sys
W = sys.argv[1]
funcs = json.load(open(f"{W}/funcs.json"))
FMF = re.compile(r"\b(fadd|fsub|fmul|fdiv|frem|fcmp|fneg|call)\b[^\n]*\b(fast|nnan|ninf|nsz|arcp|contract|afn|reassoc)\b")
ok_ext = {"pow", "exp"}

def sig(ir, name):
    m = re.search(rf"^define [^@]*?(\w+) @{name}\(([^)]*)\)", ir, re.M)
    ret_line = m.group(0)
    params = [p.split()[0] for p in m.group(2).split(",") if p.strip()]
    return m.group(1), params, "zeroext" in ret_line.split("@")[0]

def problems(ir):
    p = []
    if "@llvm.x86." in ir: p.append("x86 intrinsic")
    if " asm " in ir: p.append("inline asm")
    if FMF.search(ir): p.append("fast-math flag: " + FMF.search(ir).group(0)[:60])
    for d in re.findall(r"^declare [^@]*@\"?([\w.]+)", ir, re.M):
        if not d.startswith("llvm.") and d not in ok_ext: p.append("external " + d)
    return p

rows, comparable = [], 0
for f in funcs:
    n = f["name"]
    c = open(f"{W}/ir/{n}.orig.cpp.ll").read()
    m = open(f"{W}/ir/{n}.orig.mojo.ll").read()
    sc, sm = sig(c, "ep_" + n), sig(m, "ep_" + n)
    intr = lambda ir: sorted(set(re.findall(r"@(llvm\.[\w.]+)", ir)) - {"llvm.lifetime.start.p0", "llvm.lifetime.end.p0"})
    issues = []
    if sc[0] != sm[0]: issues.append(f"result {sc[0]} vs {sm[0]}")
    if sc[1] != sm[1]: issues.append(f"params {sc[1]} vs {sm[1]}")
    if len(sm[1]) != f["nargs"]: issues.append("hidden argument")
    issues += ["cpp: " + x for x in problems(c)] + ["mojo: " + x for x in problems(m)]
    ok = not issues
    comparable += ok
    rows.append({"name": n, "id": f["id"], "sig_cpp": sc, "sig_mojo": sm, "intrinsics_cpp": intr(c),
                 "intrinsics_mojo": intr(m), "decl_raises": f["raises"], "issues": issues, "comparable": ok})
    print(f"{n:32} {'OK ' if ok else 'NO '} ret {sc[0]}{'(zeroext)' if sc[2] else ''}/{sm[0]}{'(zeroext)' if sm[2] else ''} "
          f"args {len(sc[1])}/{len(sm[1])} intr c={intr(c)} m={intr(m)} {issues}")
json.dump(rows, open(f"{W}/f1-results.json", "w"), indent=1)
print(f"comparable: {comparable} of {len(funcs)}")
