"""The rename gene round-trips: every C++ unit's reference port, written in the placeholders the model
is shown (as a model would write it), is mapped back to the real names and passes the judge. Free:
the model is faked; Mojo builds and judges for real. Run in WSL: python3 evolve/test_rename.py [units]"""
import json, os, re, shutil, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
want = sys.argv[1].split(",") if len(sys.argv) > 1 else None
sys.argv = ["x"]
import api_run as a  # noqa: E402

units = want or sorted(f[:-5] for f in os.listdir(os.path.join(HERE, "rename"))
                       if os.path.exists(os.path.join(HERE, "cpp_units", f[:-5], "ref.mojo")))
prompts = []


def as_model_writes(n):
    """ref.mojo with the unit's real names replaced by its placeholders."""
    fwd = {real: p for p, real in json.load(open(os.path.join(HERE, "rename", f"{n}.json")))["map"].items()}
    code = open(os.path.join(HERE, "cpp_units", n, "ref.mojo")).read()
    return a.WORD.sub(lambda w: fwd.get(w.group(0), w.group(0)), code)


def fake_call(model, effort, brief, local=None, s=None, names=(), system=None):
    prompts.append(brief)
    alias = {a.shown(n): n for n in units}
    got = re.findall(r"mojo_anything/(u\d+)\.mojo|#### UNIT \d+: (u\d+)\.mojo", brief)
    shown_names = list(dict.fromkeys(x or y for x, y in got))
    text = "".join(f"{a.MARK}{s_}.mojo\n{as_model_writes(alias[s_])}\n" for s_ in shown_names)
    return text, dict(prompt=10, completion=10, cached=0, cache_write=0, reasoning=0, cost_usd=0.0), "stop"


a.call = fake_call
tmp = tempfile.mkdtemp(prefix="rename-", dir=HERE)
sys.argv = ["api_run.py", "0", "R1", "--model", "deepseek/deepseek-v4.1-flash", "--effort", "none", "--units", ",".join(units),
            "--mode", "batch", "--batch-size", "3", "--cap-scale", "2", "--cap-extra", "64", "--temperature", "0",
            "--seed", "0", "--rename", "--run-dir", os.path.relpath(tmp, a.REPO)]
try:
    a.main()
    ind = json.load(open(os.path.join(tmp, "R1", "individual.json")))
    bad = {n: r for n, r in ind["results"].items() if not (r.get("compiles") and r.get("passed") == r.get("total"))}
    leaked = [n for n in units if re.search(rf"\b{re.escape(n)}\b", "\n".join(prompts))]
    assert ind["genome"]["rename"] is True
    assert not leaked, f"unit names visible in prompts: {leaked}"
    for n, r in bad.items():
        print("FAIL", n, a.failure_text(r)[:300])
    assert not bad, f"{len(bad)} of {len(units)} failed"
    print(f"ok   rename round-trips: {len(units)} C++ reference ports written in placeholders pass after mapping back; no unit name in any prompt")
finally:
    shutil.rmtree(tmp)
