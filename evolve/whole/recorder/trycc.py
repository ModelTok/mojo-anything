"""Syntax-check files of the recorder tree with Psychrometrics.cc's flags (fast loop, no CMake).

Usage: python3 evolve/whole/recorder/trycc.py [--jobs N] [--gen] FILE...   (paths relative to the tree)
--gen adds the generated units' options (-fno-access-control). Output: errors per file in
.build/rec/trycc/<name>.err; prints a one-line summary per file.
"""
import json, os, shlex, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HOME = os.path.expanduser("~")
EP = os.path.join(HOME, "github/EnergyPlus")
TREE = os.path.join(HOME, "github/ep-rec/tree")
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".build/rec/trycc")

cc = json.load(open(os.path.join(EP, "build-full/compile_commands.json")))
e = next(x for x in cc if x["file"].endswith("src/EnergyPlus/Psychrometrics.cc"))
args = shlex.split(e["command"])
base = []
skip = False
for a in args[1:]:
    if skip:
        skip = False
        continue
    if a in ("-o", "-c", "-include"):
        skip = a != "-c"
        continue
    if a == e["file"] or a.startswith(("-Werror", "-fdiagnostics-color")) or a.endswith(".cc"):
        continue
    base.append(a.replace(EP + "/src", TREE + "/src"))
base = ["-fdiagnostics-color=never", "-include", os.path.join(TREE, "src/EnergyPlus/rec/rec_guard.hh")] + base


def run(f, gen):
    extra = ["-fno-access-control", "-O1", "-Wno-unused-parameter"] if gen else []
    cmd = ["g++", *base, *extra, "-fsyntax-only", os.path.join(TREE, f)]
    p = subprocess.run(cmd, capture_output=True, text=True)
    os.makedirs(OUT, exist_ok=True)
    name = os.path.basename(f)
    open(os.path.join(OUT, name + ".err"), "w").write(p.stderr)
    nerr = p.stderr.count(" error: ")
    return f"{f}: rc={p.returncode} errors={nerr}"


def main():
    jobs = int(sys.argv[sys.argv.index("--jobs") + 1]) if "--jobs" in sys.argv else 16
    gen = "--gen" in sys.argv
    files = [a for i, a in enumerate(sys.argv[1:], 1) if not a.startswith("--") and sys.argv[i - 1] != "--jobs"]
    with ThreadPoolExecutor(jobs) as ex:
        for line in ex.map(lambda f: run(f, gen), files):
            print(line, flush=True)


if __name__ == "__main__":
    main()
