"""Task 3: the judge fails unported stubs, attributes a broken chunk to itself alone, and (once
reference ports exist) costs one function for one bad chunk.

Run in WSL: evolve/swarm/run.sh python3 evolve/swarm/test_judge.py [slice ...]
"""
import os, sys

SW = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SW)
import judge  # noqa: E402

BROKEN = "def {name}(oops:\n    return\n"


def unported_stubs_fail_everything(name):
    r = judge.judge(name, {})
    for mode in ("isolated", "glued"):
        passed = {k: v for k, v in r[mode].items() if v[0]}
        assert not passed, f"{name}: unported stubs pass {mode} cases: {passed}"
        assert all(v[1] >= 3 for v in r[mode].values()), f"{name}: a function has fewer than 3 {mode} cases"
    assert r["swapped"] == [], r["swapped"]
    print(f"ok {name}: contract stubs fail all {sum(v[1] for v in r['glued'].values())} cases, isolated and glued")


def one_bad_chunk_costs_one_function(name):
    S = judge.Slice(name)
    ref = os.path.join(SW, "slices", name, "ref")
    files = judge.load_dir(ref) if os.path.isdir(ref) else {}
    victim = next(f for f in S.fns if S.fns[f]["callers"])  # a function others call
    fn = S.fns[victim]
    files[victim] = BROKEN.format(name=judge.C.ident(fn["name"]))
    r = judge.judge(name, files, isolated_too=False)
    assert r["swapped"] == [victim], f"{name}: swapped {r['swapped']}, expected [{victim}]"
    assert r["glued"][victim][0] == 0
    if files and len(files) == len(S.fns):
        others = {k: v for k, v in r["glued"].items() if k != victim and v[0] != v[1]}
        assert not others, f"{name}: a bad {victim} cost other functions: {others}"
        print(f"ok {name}: one bad chunk ({victim}) costs that function only")
    else:
        print(f"ok {name}: a bad chunk ({victim}) is swapped alone (no reference ports yet)")


def missing_chunk_costs_one_function(name):
    """A function with no chunk gets the stand-in a broken one gets: its callers still pass, it
    scores 0, and the end-to-end score does not count as clean."""
    S = judge.Slice(name)
    files = judge.load_dir(os.path.join(SW, "slices", name, "ref"))
    victim = next(f for f in S.fns if S.fns[f]["callers"])
    del files[victim]
    r = judge.judge(name, files, isolated_too=False)
    others = {k: v for k, v in r["glued"].items() if k != victim and v[0] != v[1]}
    assert r["glued"][victim][0] == 0 and not others, (r["glued"][victim], others)
    assert r["missing"] == [victim] and r["entry_clean"][0] == 0, (r["missing"], r["entry_clean"])
    print(f"ok {name}: a missing {victim} costs that function only; entry not clean")


if __name__ == "__main__":
    for n in sys.argv[1:] or ["extended_hi", "csv_parser", "idf_parser"]:
        unported_stubs_fail_everything(n)
        one_bad_chunk_costs_one_function(n)
        missing_chunk_costs_one_function(n)
