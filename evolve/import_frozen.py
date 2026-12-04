#!/usr/bin/env python3
"""Copy C++ tasks from the transpilers repo's frozen benchmark into evolve/cpp_units/ (the
transpilers repo is only read) and keep those whose own Mojo reference passes the judge.

Usage: evolve/import_frozen.py [<frozen_diverse.jsonl>]
Writes cpp_units/<name>/{unit.cpp,driver.cpp,ref.mojo,driver.mojo} and units.json entries with
"pool": "gepa"; prints one line per task. Tasks already in units.json are skipped.
"""
import json, os, re, shutil, subprocess, sys

EV = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(EV)
SRC = sys.argv[1] if len(sys.argv) > 1 else "/mnt/c/Github/ModelTok/transpilers/data/sft/benchmark/frozen_diverse.jsonl"


def exports(mojo):
    """The interface the driver needs: the reference's struct and def lines, bodies left out."""
    keep = []
    for line in mojo.splitlines():
        s = line.strip()
        if s.startswith(("struct ", "def ", "fn ", "trait ")) or (s.startswith("var ") and line.startswith("    ") and not line.startswith("        ")):
            keep.append(s.rstrip(":"))
    return "\n".join(keep)


def names(mojo):
    return [m.group(1) for m in re.finditer(r"^(?:struct|def|fn|trait)\s+([A-Za-z_]\w*)", mojo, flags=re.M) if not m.group(1).startswith("_")]


def main():
    units_path = os.path.join(EV, "units.json")
    units = json.load(open(units_path))
    for line in open(SRC, encoding="utf-8"):
        t = json.loads(line)
        name = t["name"]
        if name in units or name in ("Triple_generic",):
            continue
        d = os.path.join(EV, "cpp_units", name)
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, "unit.cpp"), "w").write(t["cpp_unit"].strip() + "\n")
        open(os.path.join(d, "driver.cpp"), "w").write(t["cpp_driver"].strip() + "\n")
        open(os.path.join(d, "ref.mojo"), "w").write(t["mojo_unit"].strip() + "\n")
        drv = t["mojo_driver"].strip()
        open(os.path.join(d, "driver.mojo"), "w").write(f"from unit import {', '.join(names(t['mojo_unit']))}\n\n\n{drv}\n")
        r = subprocess.run(["python3", os.path.join(EV, "eval_cpp.py"), name, os.path.join(d, "ref.mojo")],
                           capture_output=True, text=True, cwd=REPO)
        try:
            res = json.loads(r.stdout.strip().splitlines()[-1])
        except (IndexError, json.JSONDecodeError):
            res = {"compiles": False, "build_error": (r.stderr or r.stdout)[-300:]}
        ok = res.get("compiles") and res.get("passed") == res.get("total") and res.get("total", 0) > 0
        print(json.dumps(dict(name=name, category=t["category"], ok=bool(ok), passed=res.get("passed"), total=res.get("total"),
                              error=(res.get("build_error") or res.get("run_error") or "")[:160])), flush=True)
        if not ok:
            shutil.rmtree(d, ignore_errors=True)
            continue
        units[name] = {"source": f"evolve/cpp_units/{name}/unit.cpp", "lines": None, "lang": "cpp",
                       "judge": ["evolve/eval_cpp.py", name], "exports": exports(t["mojo_unit"]), "imports": "",
                       "notes": "Match the C++ exactly.", "pool": "gepa", "category": t["category"]}
        # Atomic: a run reading units.json at the same moment sees the old or the new file.
        json.dump(units, open(units_path + ".tmp", "w"), indent=2, ensure_ascii=False)
        os.replace(units_path + ".tmp", units_path)


if __name__ == "__main__":
    main()
