"""The link map of an EnergyPlus build: for every program and shared library linked, the object
files and archive members the linker took (from `-Wl,--trace` in the ninja log).

Usage: python3 evolve/whole/linkmap.py   -> evolve/whole/.build/linkmap.json and a summary
"""
import collections, json, os, re

EP = os.path.expanduser("~/github/EnergyPlus")
B = os.path.join(EP, "build-full")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build")
STEP = re.compile(r"^\[\d+/\d+\] Linking (\w+) (executable|shared library|shared module) (\S+)")
MEMBER = re.compile(r"^(\S+\.a)\((.+)\)$")


def source_of(obj):
    """CMake names objects <dir>/CMakeFiles/<target>.dir/<path>.<ext>.o; the source is <path>.<ext>."""
    m = re.search(r"CMakeFiles/[^/]+\.dir/(.+)\.o$", obj)
    return m.group(1) if m else None


def main():
    lines = open(os.path.join(B, "../build-full.log"), errors="replace").read().splitlines()
    links, cur = {}, None
    for l in lines:
        m = STEP.match(l)
        if m:
            cur = m.group(3)
            links[cur] = {"lang": m.group(1), "kind": m.group(2), "objects": [], "members": [], "shared": []}
            continue
        if cur is None or not l.startswith("/") and not l.startswith("CMakeFiles") and "(" not in l and not l.endswith(".o"):
            if l.startswith("["):
                cur = None
            continue
        mm = MEMBER.match(l)
        if mm:
            links[cur]["members"].append([os.path.relpath(mm.group(1), B) if mm.group(1).startswith(B) else mm.group(1), mm.group(2)])
        elif l.endswith(".o"):
            links[cur]["objects"].append(l)
        elif re.search(r"\.so(\.\d+)*$", l):
            links[cur]["shared"].append(l)
    os.makedirs(OUT, exist_ok=True)
    json.dump(links, open(os.path.join(OUT, "linkmap.json"), "w"), indent=1)
    # which repository sources end up in any program, by top folder
    used = collections.defaultdict(set)
    for t, v in links.items():
        for a, mem in v["members"]:
            if a.startswith("/usr") or "/envs/" in a:
                continue
            used[a].add(mem)
        for o in v["objects"]:
            if "CMakeFiles" in o:
                used["(objects)"].add(o)
    print(f"{len(links)} link steps")
    for t, v in sorted(links.items()):
        print(f"  {t:60s} {v['kind']:15s} objs {len(v['objects']):4d} members {len(v['members']):5d} "
              f"shared {sorted({os.path.basename(s).split('.so')[0] for s in v['shared']})}")
    sysarch = collections.Counter()
    for v in links.values():
        for a, mem in v["members"]:
            if a.startswith("/usr") or "/envs/" in a:
                sysarch[os.path.basename(a)] += 1
    print("system archives used:", dict(sysarch))


if __name__ == "__main__":
    main()
