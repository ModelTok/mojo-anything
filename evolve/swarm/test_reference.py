"""Task 4: the hand-written reference ports pass every recorded case, isolated and glued.

That proves the oracle, the contract and the judge together: each reference chunk builds against
the contract alone (its isolated build), agrees with the C++ on its own logic (isolated, callees
replayed) and with its real callees (glued), and the entry points agree end to end. That an
unported function fails its cases is test_judge.py's unported_stubs_fail_everything.

Run in WSL: evolve/swarm/run.sh python3 evolve/swarm/test_reference.py [slice ...]
"""
import json, os, sys

SW = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SW)
import judge  # noqa: E402


def check(name):
    ref = os.path.join(SW, "slices", name, "ref")
    files = judge.load_dir(ref)
    S = judge.Slice(name)
    missing = sorted(set(S.fns) - set(files))
    assert not missing, f"{name}: no reference port for {missing}"
    r = judge.judge(name, files)
    json.dump(r, open(os.path.join(SW, ".build", f"{name}-reference.json"), "w"), indent=1)
    bad = []
    for mode in ("isolated", "glued"):
        for fid, (p, t) in r[mode].items():
            if p != t:
                why = (r.get("isolated_fails", {}).get(fid) if mode == "isolated" else r["fails"].get(fid)) or \
                    r["build_errors"].get(fid) or r["build_errors"].get(f"glued:{fid}")
                bad.append(f"{mode} {fid}: {p}/{t} {json.dumps(why)[:600]}")
    assert not r["build_errors"], f"{name}: build errors {json.dumps(r['build_errors'])[:3000]}"
    assert not bad, f"{name}:\n" + "\n".join(bad)
    assert r["entry"][0] == r["entry"][1] > 0
    total = sum(t for _, t in r["glued"].values())
    print(f"ok {name}: reference ports pass {total}/{total} cases isolated and glued, entry {r['entry'][0]}/{r['entry'][1]}")


if __name__ == "__main__":
    for n in sys.argv[1:] or ["extended_hi", "csv_parser", "idf_parser"]:
        check(n)
