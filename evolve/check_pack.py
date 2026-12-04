#!/usr/bin/env python3
"""Build the Mojo examples in one pack file with --Werror (GEPA's fact check).
An example is the text after a line `Mojo 1.2:` up to the next line ending in `:` that is not code,
or a fenced ```mojo block. A pack with no example passes (it holds facts only).
Usage: evolve/check_pack.py <pack.md>   prints {"ok": bool, "examples": n, "error": "..."}"""
import json, os, re, shutil, subprocess, sys, tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


CODE_START = re.compile(r"(def |struct |trait |fn |@\w|comptime |from \S+ import |import )")


def examples(text):
    """Mojo code in the pack wherever it sits: fenced ```mojo blocks, and runs of lines that start
    at column 0 with def/struct/trait/@decorator/import plus their indented bodies. A line ending in
    `{`, `}` or `;` is C++ and never starts a block."""
    out = [m.group(1) for m in re.finditer(r"```mojo\n(.*?)```", text, flags=re.S)]
    text = re.sub(r"```.*?```", "", text, flags=re.S)
    block = []
    for line in text.splitlines() + ["END"]:   # a prose line, so the last block is flushed
        starts = bool(CODE_START.match(line)) and not re.search(r"[{};]\s*$", line)
        if starts or (block and (not line.strip() or line[:1].isspace())):
            if line[:1].isspace() and re.search(r"[{};]\s*$", line):
                continue
            block.append(line)
        elif block:
            out.append("\n".join(block))
            block = []
    return [e.strip() + "\n" for e in out if e.strip()]


def references(code):
    """Mojo checks a function's body only when something refers to it: an example built with a bare
    `import unit` passed with `return "s"` in an Int function. Refer to every non-generic function
    and every method of a non-generic struct; generic ones cannot be named without parameters."""
    refs, struct = [], None
    for line in code.splitlines():
        m = re.match(r"(def|fn) (\w+)\s*\(", line)
        if m:
            refs.append(m.group(2))
            struct = None
            continue
        m = re.match(r"struct (\w+)\s*[(:]", line)
        if m:
            struct = m.group(1)
            continue
        if re.match(r"\S", line):
            struct = None
        m = re.match(r"    (?:def|fn) (\w+)\s*\(", line)
        if m and struct and not m.group(1).startswith("__"):
            refs.append(f"{struct}.{m.group(1)}")
    return refs


def build(code):
    work = tempfile.mkdtemp(prefix="evolve-pack-")
    try:
        open(os.path.join(work, "unit.mojo"), "w").write(code)
        body = "".join(f"    var r{i} = unit.{r}\n    _ = r{i}\n" for i, r in enumerate(references(code))) or "    pass\n"
        open(os.path.join(work, "main.mojo"), "w").write("import unit\n\n\ndef main():\n" + body)
        b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                            "-I", work, os.path.join(work, "main.mojo"), "-o", os.path.join(work, "m")], capture_output=True, text=True)
        return b.returncode == 0, "\n".join(l for l in b.stderr.splitlines() if "error" in l)[:1200]
    finally:
        shutil.rmtree(work, ignore_errors=True)


def main():
    ex = examples(open(sys.argv[1], encoding="utf-8").read())
    for code in ex:
        ok, err = build(code)
        if not ok:
            print(json.dumps(dict(ok=False, examples=len(ex), error=err, code=code[:1500])))
            return
    print(json.dumps(dict(ok=True, examples=len(ex), error="")))


main()
