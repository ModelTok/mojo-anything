"""Which archive members end up in the EnergyPlus binaries: a member is linked when the final
binary defines one of the symbols the member defines (nm --defined-only on both).

Usage: python3 evolve/whole/linked_members.py  -> evolve/whole/.build/linked.json and a summary
"""
import collections, json, os, re, subprocess

EP = os.path.expanduser("~/github/EnergyPlus")
B = os.path.join(EP, "build-full")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build")
FINALS = ["Products/libenergyplusapi.so.27.1.0", "Products/energyplus_tests", "Products/energyplus-27.1.0"]


def defined(path):
    out = subprocess.run(["nm", "--defined-only", "-P", path], capture_output=True, text=True).stdout
    return {l.split()[0] for l in out.splitlines() if l and not l.endswith(":") and len(l.split()) >= 2
            and l.split()[1] in "TtDdBbRrWVuiGgSs"}


def members(archive):
    out = subprocess.run(["nm", "--defined-only", "-P", "-A", archive], capture_output=True, text=True).stdout
    by = collections.defaultdict(set)
    for l in out.splitlines():
        m = re.match(r"^\S+\[(.+?)\]: (\S+) (\S)", l)
        if m and m.group(3) in "TDBRWVuiGS":  # global definitions only: local ones can repeat across members
            by[m.group(1)].add(m.group(2))
    return by


def lines_of(src):
    try:
        return sum(1 for _ in open(src, errors="replace"))
    except OSError:
        return 0


def main():
    lm = json.load(open(os.path.join(OUT, "linkmap.json")))
    archives = sorted({o for t in FINALS for o in lm[t]["objects"] if o.endswith(".a")} |
                      {o for t in FINALS for o in lm[t]["objects"] if o.endswith(".a")})
    # ld --trace lists archives among "objects" lines ending .a? collect from the trace text instead
    trace_archives = set()
    for t in FINALS:
        for o in lm[t].get("objects", []):
            pass
    log = open(os.path.join(EP, "build-full.log"), errors="replace").read().splitlines()
    for l in log:
        if l.endswith(".a") and not l.startswith(("/usr", "[")) and "/envs/" not in l:
            trace_archives.add(l.strip())
    final_syms = set()
    for f in FINALS:
        final_syms |= defined(os.path.join(B, f))
    result, total = {}, collections.Counter()
    for a in sorted(trace_archives):
        path = os.path.join(B, a)
        if not os.path.exists(path):
            continue
        used = {m: s for m, s in members(path).items() if s & final_syms}
        result[a] = sorted(used)
        total[a] = len(used)
    # sources: objects of the finals plus linked archive members, mapped to source files
    src_dirs = collections.Counter()
    sources = set()
    for a, mems in result.items():
        for m in mems:
            sources.add((a, m))
    json.dump({"archives": result}, open(os.path.join(OUT, "linked.json"), "w"), indent=1)
    for a, n in sorted(total.items(), key=lambda x: -x[1]):
        print(f"{n:5d} members linked from {a}")


if __name__ == "__main__":
    main()
