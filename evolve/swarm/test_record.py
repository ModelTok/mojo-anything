"""Task 1: the recorder gives every function of a slice cases from the original C++.

Run in WSL: evolve/swarm/run.sh python3 evolve/swarm/test_record.py [slice ...]
"""
import hashlib, json, os, subprocess, sys

SW = os.path.dirname(os.path.abspath(__file__))


def digest(d):
    h = hashlib.sha256()
    for root, _, files in sorted(os.walk(d)):
        for f in sorted(files):
            h.update(f.encode())
            h.update(open(os.path.join(root, f), "rb").read())
    return h.hexdigest()


def record(name):
    r = subprocess.run([sys.executable, os.path.join(SW, "record.py"), name], capture_output=True, text=True)
    assert r.returncode == 0, f"record.py {name} failed:\n{r.stdout[-2000:]}\n{r.stderr[-3000:]}"
    return r.stdout


def cases(name, key):
    p = os.path.join(SW, "slices", name, "cases", key + ".jsonl")
    assert os.path.exists(p), f"{name}: no cases for {key}"
    return [json.loads(l) for l in open(p, encoding="utf-8")]


def check(name):
    out = record(name)
    sl = json.load(open(os.path.join(SW, "slices", name, "slice.json")))
    for key in sl["functions"]:
        cs = cases(name, key)
        assert len(cs) >= 3, f"{name}: {key} has {len(cs)} cases, needs 3"
        for c in cs:
            for k in ("caller", "args", "self", "args_after", "self_after", "state", "state_after", "out", "raised", "calls"):
                assert k in c, f"{name}: {key} case lacks {k}"
    if name == "extended_hi":
        assert all(c["state"] is not None for c in cases(name, "EnergyPlus::ExtendedHI::heatindex"))
        sr = cases(name, "EnergyPlus::General::SolveRoot")
        assert all(c["caller"] for c in sr), "a SolveRoot case has no caller"
        assert all(c["evals"] for c in sr), "a SolveRoot case has no evaluations of f"
        assert any(c["calls"] for c in cases(name, "EnergyPlus::ExtendedHI::find_T"))
    first = digest(os.path.join(SW, "slices", name, "cases"))
    record(name)
    assert digest(os.path.join(SW, "slices", name, "cases")) == first, f"{name}: a second recording differs"
    print(out.strip().splitlines()[-1])
    print(f"ok {name}: {len(sl['functions'])} functions, each with >= 3 cases, recording repeatable")


if __name__ == "__main__":
    for n in sys.argv[1:] or ["extended_hi", "csv_parser", "idf_parser"]:
        check(n)
