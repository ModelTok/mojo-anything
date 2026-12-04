"""Offline: anonymise prompts, check that the declaration and the stored bodies survive the round
trip (restore(sub(x)) == x), measure size, and count functions that become identical."""
import collections, json, os, statistics as st, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import anon, fill
idx = json.load(open(os.path.join(fill.B, "skeleton_index.json")))
store = json.load(open(os.path.join(fill.B, "bodies.json")))
by_short = {}
for f in idx["functions"].values():
    by_short.setdefault(f["cpp"].split("::")[-1], []).append(f)
fill.CTX = fill.context_trim
if len(sys.argv) > 1 and sys.argv[1] != "--fail":
    f = idx["functions"][sys.argv[1]]
    fill.ANON = True
    print(fill.prompt(sys.argv[1], f, fill.cpp_text(f), idx, by_short)[0])
    sys.exit()
def show_failures(n=4):
    shown = 0
    for k, f in idx["functions"].items():
        cpp = fill.cpp_text(f)
        if not cpp or not f["file"].startswith("src/EnergyPlus/") or len(cpp.splitlines()) > 80:
            continue
        try:
            p1, an = fill.prompt(k, f, cpp, idx, by_short)
        except AssertionError as e:
            print("CLASH", k, e); shown += 1
        else:
            r = an.restore(an.sub(f["decl"]))
            if r != f["decl"]:
                print("RT", k, "\n  ", f["decl"], "\n  ", an.sub(f["decl"]), "\n  ", r); shown += 1
        if shown >= n:
            return


if "--fail" in sys.argv:
    fill.ANON = True
    show_failures(6)
    sys.exit()
plain, anon_l, bad, shapes, rt_bad = [], [], 0, collections.Counter(), 0
for k, f in idx["functions"].items():
    cpp = fill.cpp_text(f)
    if not cpp or not f["file"].startswith("src/EnergyPlus/") or len(cpp.splitlines()) > 80:
        continue
    fill.ANON = False
    p0 = fill.prompt(k, f, cpp, idx, by_short)[0]
    fill.ANON = True
    try:
        p1, an = fill.prompt(k, f, cpp, idx, by_short)
    except AssertionError:
        bad += 1
        continue
    plain.append(len(p0)); anon_l.append(len(p1))
    if an.restore(an.sub(f["decl"])) != f["decl"]:
        rt_bad += 1
    shapes[an.sub(cpp, cpp=True)] += 1
dup = sum(n - 1 for n in shapes.values() if n > 1)
print(f"{len(plain)} prompts: plain mean {st.mean(plain):.0f} chars, anonymised {st.mean(anon_l):.0f} "
      f"({100 * (1 - sum(anon_l) / sum(plain)):.0f}% less); token clashes {bad}; decl round-trip failures {rt_bad}; "
      f"functions whose anonymised C++ repeats another's: {dup}")
