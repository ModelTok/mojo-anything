#!/usr/bin/env python3
"""Build every knowledge pack's Mojo example with --Werror. A pack's example is the text after the
line `Mojo 1.2:` to the end of the file; packs without that line hold facts only.
Usage: evolve/check_knowledge.py   (exit 0 when every example builds)"""
import os, shutil, subprocess, sys, tempfile

EV = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(EV)
DIR = os.path.join(EV, "knowledge")


def example(text):
    lines = text.splitlines()
    return "\n".join(lines[lines.index("Mojo 1.2:") + 1:]) + "\n" if "Mojo 1.2:" in lines else None


def main():
    bad = 0
    for name in sorted(os.listdir(DIR)):
        code = example(open(os.path.join(DIR, name), encoding="utf-8").read())
        if code is None:
            print("facts", name)
            continue
        work = tempfile.mkdtemp(prefix="evolve-pack-")
        try:
            open(os.path.join(work, "unit.mojo"), "w").write(code)
            open(os.path.join(work, "main.mojo"), "w").write("import unit\n\n\ndef main():\n    pass\n")
            b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                                "-I", work, os.path.join(work, "main.mojo"), "-o", os.path.join(work, "m")],
                               capture_output=True, text=True)
        finally:
            shutil.rmtree(work, ignore_errors=True)
        if b.returncode == 0:
            print("ok", name)
        else:
            bad = 1
            print("FAIL", name, "\n".join(l for l in b.stderr.splitlines() if "error" in l)[:800])
    sys.exit(bad)


main()
