#!/usr/bin/env python3
"""Fitness of a candidate port of src/codegen_py.rs (`py`) or src/codegen_batch.rs (`batch`).

Usage: evolve/eval2.py <py|batch> <candidate.mojo> [<agent tokens>]
Reference answers come from ~/ma-scratch/ref2, a Rust binary linked against this crate
(cases: evolve/cases_rust_literal.jsonl; `<none>` stands for None, U+001F joins Batch fields).
"""
import json, os, shutil, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from eval_common import pure, tokens

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = os.path.join(REPO, "evolve", "cases_rust_literal.jsonl")
REF = os.path.join(REPO, "target", "debug", "ref2")
UNITS = {"py": ("codegen_py", ["rust_literal"]), "batch": ("codegen_batch", ["pascal", "parse_batch"])}
DRIVER = '''from std.sys import argv
from mojo_anything.codegen_py import rust_literal
from mojo_anything.codegen_batch import pascal, parse_batch


def main() raises:
    var a = argv()
    var f = String(a[1])
    var i = String(a[2])
    if f == "rust_literal":
        var r = rust_literal(i)
        print(r.value() if r else "<none>", end="")
    elif f == "pascal":
        print(pascal(i), end="")
    else:
        var b = parse_batch(i)
        print(b.value().function + "\x1f" + b.value().param if b else "<none>", end="")
'''
STUB = {"codegen_py": "def rust_literal(default: String) -> Optional[String]:\n    return None\n",
        "codegen_batch": "@fieldwise_init\nstruct Batch(Copyable, Movable):\n    var function: String\n    var param: String\n\n\ndef parse_batch(spec: String) -> Optional[Batch]:\n    return None\n\n\ndef pascal(name: String) -> String:\n    return name\n"}


def main():
    unit, cand = sys.argv[1], os.path.abspath(sys.argv[2])
    agent_tokens = int(sys.argv[3]) if len(sys.argv) > 3 else None
    mod, fns = UNITS[unit]
    code = pure(open(cand, encoding="utf-8").read())
    result = {"candidate": os.path.relpath(cand, REPO), "code_lines": len(code), "code_tokens": tokens(code)}
    cases = [json.loads(l) for l in open(CASES, encoding="utf-8")]
    cases = [c for c in cases if c["fn"] in fns]
    ref = subprocess.run([REF], input="".join(json.dumps(c, ensure_ascii=False) + "\n" for c in cases),
                         capture_output=True, text=True, check=True).stdout.splitlines()
    want = [json.loads(l) for l in ref]
    work = tempfile.mkdtemp(prefix="evolve-")
    try:
        src = os.path.join(work, "src", "mojo_anything")
        shutil.copytree(os.path.join(REPO, "tool", "src"), os.path.join(work, "src"))
        for m, text in STUB.items():
            open(os.path.join(src, m + ".mojo"), "w").write(text)
        shutil.copy(cand, os.path.join(src, mod + ".mojo"))
        open(os.path.join(work, "drv.mojo"), "w").write(DRIVER)
        b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                            "-I", os.path.join(work, "src"), os.path.join(work, "drv.mojo"), "-o", os.path.join(work, "drv")],
                           capture_output=True, text=True)
        result["compiles"] = b.returncode == 0
        passed, fails = 0, []
        if b.returncode == 0:
            for c, w in zip(cases, want):
                got = subprocess.run([os.path.join(work, "drv"), c["fn"], c["input"]], capture_output=True, text=True).stdout
                if got == w:
                    passed += 1
                else:
                    fails.append({"case": c, "want": w, "got": got})
        else:
            result["build_error"] = "\n".join([l for l in b.stderr.splitlines() if "error:" in l][:8]) or b.stderr[-600:]
        result["passed"], result["total"], result["fails"] = passed, len(cases), fails
    finally:
        shutil.rmtree(work, ignore_errors=True)
    if agent_tokens:
        result["agent_tokens"] = agent_tokens
    print(json.dumps(result, ensure_ascii=False))


main()
