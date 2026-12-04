"""Task 2: the generated contract builds, and every recorded function has exactly one chunk.

Run in WSL: evolve/swarm/run.sh python3 evolve/swarm/test_contract.py [slice ...]
"""
import json, os, subprocess, sys

SW = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SW)


def check(name):
    r = subprocess.run([sys.executable, os.path.join(SW, "contract.py"), name], capture_output=True, text=True)
    assert r.returncode == 0, f"contract.py {name} failed:\n{r.stdout[-2000:]}\n{r.stderr[-3000:]}"
    d = os.path.join(SW, "slices", name)
    sl = json.load(open(os.path.join(d, "slice.json")))
    chunks = json.load(open(os.path.join(d, "chunks.json")))["chunks"]
    fns = [c for c in chunks if c["kind"] == "function"]
    ids = [c["id"] for c in fns]
    assert sorted(ids) == sorted(sl["functions"]), f"{name}: chunks {sorted(set(ids) ^ set(sl['functions']))} differ"
    names = [c["mojo_name"] for c in chunks]
    assert len(names) == len(set(names)), f"{name}: mojo_name not unique"
    for c in fns:
        assert c["signature"].startswith(("def ", "@staticmethod")), c["signature"]
        assert set(c["callees"]) <= set(ids), f"{c['id']}: callee outside the slice"
        for k in c["callers"]:
            assert c["id"] in next(x for x in fns if x["id"] == k)["callees"]
    if name == "extended_hi":
        sr = next(c for c in fns if c["id"] == "EnergyPlus::General::SolveRoot")
        assert "def(Float64) raises -> Float64" in sr["signature"], sr["signature"]
        assert "EnergyPlus::General::SolveRoot" in next(c for c in fns if c["id"].endswith("find_T"))["callees"]
    import judge  # builds the contract alone, as every isolated build starts from it
    err = judge.build_check(name)
    assert err is None, f"{name}: contract.mojo does not build:\n{err}"
    print(f"ok {name}: {len(fns)} function chunks, {len(chunks) - len(fns)} types, contract builds")


if __name__ == "__main__":
    for n in sys.argv[1:] or ["extended_hi", "csv_parser", "idf_parser"]:
        check(n)
