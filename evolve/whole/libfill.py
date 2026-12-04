"""Ports a whole C++ header (and its .cc) to one Mojo module with an OpenRouter model, inside a Mojo
package it may import from; checks the package with `mojo package` and repairs from the errors.

    python3 evolve/whole/libfill.py --src a.hh[,a.cc] --pkg <package dir> --out <Name>.mojo
        [--model M] [--repair 3] [--budget 0.5] [--note "extra instruction"]

The prompt holds: the conventions of glossary/objexx/REPORT.md, the API of every module already in
the package (struct, trait, def and comptime lines only), and the C++. The module is written into a
scratch copy of the package; it lands in --pkg only when the package builds with it.
Writes evolve/whole/.build/libfill/<out>/ (prompts, replies, log.json).
"""
import json, os, re, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, ".build")
EVOLVE = os.path.dirname(HERE)
REPO = os.path.dirname(EVOLVE)
sys.path.insert(0, EVOLVE)
import api_run  # noqa: E402

SYSTEM = """You translate one C++ header (with its source file, if given) into one Mojo 1.2 module,
faithfully: every class, function, overload and constant it declares, the same logic, the same order of
floating-point operations, the same integer widths. No new classes or functions that the C++ does not have
(private helpers it needs may start with `_`). Reply with the whole module in one ```mojo block, nothing else.

Mojo 1.2 facts: no classes or inheritance (structs, traits); `def` functions, `raises` where they can fail;
`out self` constructors, `mut self` methods, `ref` for references; `List[T]`, `Dict[K, V]`,
`Optional[T]`, `Array[T, N]` (from std.collections); `.copy()` copies a List; `x^` moves; no `len()` on
String (use `byte_length()`); `comptime` for constants; generics as `struct S[T: Copyable & Movable]`;
`Float64(0.1)` keeps a literal's double rounding; no implicit conversions between integer widths.
Relative imports inside the package: `from .Module import Name`.

""" + open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "idioms.md")).read()


def api_of(path):
    """The declaration lines of a Mojo module (top level and members), bodies dropped."""
    out = []
    for l in open(path, errors="replace"):
        s = l.rstrip()
        if re.match(r"^(    )?(struct|trait|def|comptime|var|alias|@)\b", s.lstrip()) and (len(s) - len(s.lstrip())) <= 4:
            out.append(s)
    return "\n".join(out)


def conventions():
    t = open(os.path.join(HERE, "glossary", "objexx", "REPORT.md")).read()
    m = re.search(r"## Conventions.*?(?=\n## )", t, re.S)
    return m.group(0) if m else ""


def check(pkg_copy, work):
    r = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "package", pkg_copy,
                        "-o", os.path.join(work, "pkg.mojoc")], capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr


def main():
    a = sys.argv
    opt = lambda k, d: a[a.index(k) + 1] if k in a else d
    srcs = opt("--src", "").split(",")
    pkg, out = opt("--pkg", ""), opt("--out", "")
    model, repair, budget = opt("--model", "deepseek/deepseek-v4.1-flash"), int(opt("--repair", "3")), float(opt("--budget", "0.5"))
    work = os.path.join(B, "libfill", out.replace(".mojo", ""))
    os.makedirs(work, exist_ok=True)
    apis = "\n\n".join(f"# module .{os.path.basename(f)[:-5]}\n{api_of(os.path.join(pkg, f))}"
                       for f in sorted(os.listdir(pkg)) if f.endswith(".mojo") and f != "__init__.mojo" and f != out)
    cpp = "\n\n".join(f"// ===== {s}\n{open(s, errors='replace').read()}" for s in srcs if s)
    fix = "--fix" in a  # repair the existing module `out` in place: minimal edits, then the tests must pass
    if fix:
        cur = open(os.path.join(pkg, out)).read()
        _, blog0 = check(pkg, work)
        e0 = [l for l in blog0.splitlines() if " error: " in l and "/" + out + ":" in l]
        if not e0:
            print(f"{out}: no errors of its own")
            return
        cpp = (f"// The Mojo module `{out}` below fails to compile. Fix ONLY the lines the errors name, with the "
               f"smallest change that keeps the behaviour; keep everything else byte for byte.\n```mojo\n{cur}```\n\n"
               "Errors:\n" + "\n".join(e0[:40]) + (f"\n\nC++ it translates:\n{cpp}" if cpp else ""))
    base = (f"Conventions of this Mojo translation (follow them):\n{conventions()}\n\n"
            f"Modules already in the package (declarations only):\n{apis}\n\n"
            + (f"Note: {opt('--note', '')}\n\n" if "--note" in a else "")
            + f"C++ to translate into the module `{out}`:\n{cpp}")
    s = {"temperature": 0.0, "seed": 0, "max_tokens": 32000}
    spent, log, code, errs = 0.0, [], None, None
    for rnd in range(1 + repair):
        if spent > budget:
            break
        p = base if errs is None else base + f"\n\nYour previous module:\n```mojo\n{code}```\n\nMojo compiler errors:\n{errs}\n\nFix them; reply with the whole module again."
        text, usage, finish = api_run.call(model, "none", p, None, s, (), SYSTEM)
        cost = (usage or {}).get("cost_usd") or 0.0
        spent += cost
        open(os.path.join(work, f"prompt-r{rnd}.txt"), "w").write(p)
        open(os.path.join(work, f"reply-r{rnd}.txt"), "w").write(text or "")
        m = re.search(r"```mojo\n(.*?)```", text or "", re.S)
        code = m.group(1) if m else api_run.clean(text or "")
        cp = os.path.join(work, "pkg")
        shutil.rmtree(cp, ignore_errors=True)
        shutil.copytree(pkg, cp)
        open(os.path.join(cp, out), "w").write(code)
        rc, blog = check(cp, work)
        e = [l for l in blog.splitlines() if " error: " in l]
        log.append({"round": rnd, "finish": finish, "cost": cost, "lines": code.count("\n"), "errors": len(e), "rc": rc})
        print(f"round {rnd}: {code.count(chr(10))} lines, {len(e)} errors, ${cost:.4f}")
        mine = [l for l in e if "/" + out + ":" in l] if fix else e
        if (rc == 0 and not e) or (fix and not mine):
            old = open(os.path.join(pkg, out)).read() if os.path.exists(os.path.join(pkg, out)) else None
            open(os.path.join(pkg, out), "w").write(code)
            if "--test" in a:
                t = subprocess.run(["bash", "-c", opt("--test", "")], capture_output=True, text=True)
                log[-1]["test_rc"] = t.returncode
                open(os.path.join(work, f"test-r{rnd}.log"), "w").write(t.stdout + t.stderr)
                print(f"  tests exit {t.returncode}: {(t.stdout + t.stderr).strip().splitlines()[-1:]}")
                if t.returncode != 0:
                    if old is not None:
                        open(os.path.join(pkg, out), "w").write(old)
                    errs = "The module compiled but the tests failed:\n" + (t.stdout + t.stderr)[-3000:]
                    continue
            log[-1]["accepted"] = True
            break
        e = mine
        errs = "\n".join(e[:40])
    ok = bool(log) and log[-1].get("accepted", False)
    json.dump({"model": model, "srcs": srcs, "out": out, "ok": ok, "spent": spent, "rounds": log},
              open(os.path.join(work, "log.json"), "w"), indent=1)
    print(f"{'accepted' if ok else 'not accepted'}: {out}, ${spent:.4f}")


if __name__ == "__main__":
    main()
