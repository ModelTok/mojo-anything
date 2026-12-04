#!/usr/bin/env python3
"""Fitness of a candidate Mojo port of a C++ unit in evolve/cpp_units/<name>/.

Usage: evolve/eval_cpp.py <name> <candidate.mojo> [<agent tokens>]
The expected output is the original C++ (unit.cpp + driver.cpp) built with g++ and run; it is
cached in expected.txt. The candidate is built as unit.mojo beside driver.mojo with --Werror.
Each output line is a case. Lines that parse as numbers on both sides compare as numbers, so the
C++ side's "%.17g" and Mojo's shortest float form ("6" against "6.0") are equal exactly when the
values are; everything else compares as text.
"""
import hashlib, json, os, shutil, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from eval_common import pure, tokens

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UNITS = os.path.join(REPO, "evolve", "cpp_units")
PRELUDE = ("#include <cstdio>\n#include <cmath>\n#include <string>\n#include <vector>\n#include <map>\n"
           "#include <stdexcept>\nusing namespace std;\n")


def expected(name):
    d = os.path.join(UNITS, name)
    cache, stamp = os.path.join(d, "expected.txt"), os.path.join(d, "expected.sha")
    # The cache is valid only for the exact C++ it came from.
    h = hashlib.sha256((PRELUDE + open(os.path.join(d, "unit.cpp")).read() + "\0" +
                        open(os.path.join(d, "driver.cpp")).read()).encode()).hexdigest()
    if os.path.exists(cache) and os.path.exists(stamp) and open(stamp).read().strip() == h:
        return open(cache, encoding="utf-8").read().splitlines()
    work = tempfile.mkdtemp(prefix="evolve-cpp-")
    try:
        src = os.path.join(work, "main.cpp")
        open(src, "w").write(PRELUDE + open(os.path.join(d, "unit.cpp")).read() + "\n" +
                             open(os.path.join(d, "driver.cpp")).read())
        exe = os.path.join(work, "main")
        b = subprocess.run(["g++", "-std=c++17", "-O1", "-ffp-contract=off", src, "-o", exe],
                           capture_output=True, text=True)
        if b.returncode != 0:
            sys.exit(f"the C++ oracle for {name} does not build:\n{b.stderr[-1500:]}")
        out = subprocess.run([exe], capture_output=True, text=True, check=True).stdout
    finally:
        shutil.rmtree(work, ignore_errors=True)
    open(cache, "w", encoding="utf-8").write(out)
    open(stamp, "w").write(h + "\n")
    return out.splitlines()


def same(want, got):
    if want == got:
        return True
    try:
        return float(want) == float(got)
    except ValueError:
        return False


def main():
    name, cand = sys.argv[1], os.path.abspath(sys.argv[2])
    agent_tokens = int(sys.argv[3]) if len(sys.argv) > 3 else None
    want = expected(name)
    code = pure(open(cand, encoding="utf-8").read())
    result = {"candidate": os.path.relpath(cand, REPO), "code_lines": len(code), "code_tokens": tokens(code),
              "passed": 0, "total": len(want), "fails": []}
    work = tempfile.mkdtemp(prefix="evolve-")
    try:
        shutil.copy(cand, os.path.join(work, "unit.mojo"))
        shutil.copy(os.path.join(UNITS, name, "driver.mojo"), os.path.join(work, "driver.mojo"))
        exe = os.path.join(work, "drv")
        b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                            "--fp-mode", "contract=off",   # the g++ oracle uses -ffp-contract=off
                            "-I", work, os.path.join(work, "driver.mojo"), "-o", exe], capture_output=True, text=True)
        result["compiles"] = b.returncode == 0
        if b.returncode != 0:
            result["build_error"] = "\n".join([l for l in b.stderr.splitlines() if "error:" in l][:8]) or b.stderr[-600:]
        else:
            try:
                r = subprocess.run([exe], capture_output=True, text=True, timeout=30)
                got = r.stdout.splitlines()
                if r.returncode != 0:
                    result["run_error"] = f"exit {r.returncode}: {r.stderr[-300:]}"
            except subprocess.TimeoutExpired:
                got, result["run_error"] = [], "timed out after 30 s"
            for i, w in enumerate(want):
                g = got[i] if i < len(got) else None
                if g is not None and same(w, g):
                    result["passed"] += 1
                else:
                    result["fails"].append({"line": i + 1, "want": w, "got": g})
    finally:
        shutil.rmtree(work, ignore_errors=True)
    if agent_tokens:
        result["agent_tokens"] = agent_tokens
    print(json.dumps(result, ensure_ascii=False))


main()
