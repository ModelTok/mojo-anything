"""Size of the book: source lines of every translation unit the binaries link (linked archive members
and direct objects), grouped by library, plus the headers of the repository those units include.

Usage: python3 evolve/whole/book_size.py   (after linkmap.py and linked_members.py)
"""
import collections, json, os, re, subprocess

EP = os.path.expanduser("~/github/EnergyPlus")
B = os.path.join(EP, "build-full")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build")


def n_lines(p):
    try:
        with open(p, "rb") as f:
            return f.read().count(b"\n")
    except OSError:
        return 0


def main():
    cc = json.load(open(os.path.join(B, "compile_commands.json")))
    by_obj = {}
    for e in cc:
        out = e.get("output") or re.search(r"-o (\S+)", e["command"]).group(1)
        by_obj[os.path.normpath(os.path.join(e["directory"], out))] = e["file"]
    by_member = collections.defaultdict(list)
    for o, src in by_obj.items():
        by_member[os.path.basename(o)].append((o, src))
    linked = json.load(open(os.path.join(OUT, "linked.json")))["archives"]
    lm = json.load(open(os.path.join(OUT, "linkmap.json")))
    units = {}
    for a, mems in linked.items():
        adir = os.path.dirname(os.path.join(B, a))
        for m in mems:
            cands = by_member.get(m, [])
            src = cands[0][1] if len(cands) == 1 else next((s for o, s in cands if a.split("/")[-1].replace("lib", "").split(".")[0].lower() in o.lower()), cands[0][1] if cands else None)
            if src:
                units[src] = a
    for t, v in lm.items():
        for o in v["objects"]:
            p = os.path.normpath(os.path.join(B, o))
            if p in by_obj:
                units.setdefault(by_obj[p], t)
            elif o.endswith(".o") and "CMakeFiles" in o:
                m = re.search(r"CMakeFiles/[^/]+\.dir/(.+)\.o$", o)
                if m:  # Fortran objects are not in compile_commands
                    rel = m.group(1)
                    for root in (EP, os.path.join(EP, "src")):
                        for cand in subprocess.run(["bash", "-c", f"ls {root}/**/{os.path.basename(rel)} 2>/dev/null"],
                                                   capture_output=True, text=True).stdout.split():
                            units.setdefault(cand, t)
                            break
    groups = collections.Counter()
    langs = collections.Counter()
    for src, owner in units.items():
        rel = os.path.relpath(src, EP)
        top = rel.split("/")[1] if rel.startswith(("third_party/", "src/")) else rel.split("/")[0]
        n = n_lines(src)
        groups[(rel.split("/")[0], top)] += n
        langs[os.path.splitext(src)[1]] += n
    # repository headers anywhere under src/ and third_party/ that the type model saw declarations in
    tm_path = os.path.join(OUT, "typemodel.json")
    hdr = 0
    if os.path.exists(tm_path):
        tm = json.load(open(tm_path))
        files = {v["file"] for kind in ("records", "enums", "typedefs", "globals", "functions") for v in tm[kind].values()}
        hdr = sum(n_lines(os.path.join(EP, f)) for f in files if f.endswith((".hh", ".h", ".hpp")))
    print(f"linked translation units: {len(units)}, lines {sum(groups.values())}")
    for (root, top), n in groups.most_common(40):
        print(f"  {n:8d}  {root}/{top}")
    print("by extension:", dict(langs.most_common()))
    print(f"repository headers declaring something (EnergyPlus units only so far): {hdr} lines")
    json.dump({"units": units}, open(os.path.join(OUT, "book.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
