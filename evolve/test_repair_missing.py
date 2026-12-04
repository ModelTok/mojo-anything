"""A unit missing from the first reply goes through repair in a fresh call. Free: the model is faked
with the reference ports; Mojo builds and judges for real. Run in WSL: ma 'python3 evolve/test_repair_missing.py'"""
import json, os, shutil, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = ["x"]
import api_run as a  # noqa: E402

ref = lambda n: open(os.path.join(HERE, "cpp_units", n, "ref.mojo")).read()
prompts = []


def fake_call(model, effort, brief, local=None, s=None, names=(), system=None):
    prompts.append((list(names), brief, s.get("max_tokens")))
    if len(names) > 1:   # the batch: int_pow comes back, gray_code is left out
        text = f"{a.MARK}int_pow.mojo\n{ref('int_pow')}"
    else:
        text = ref(names[0])
    return text, dict(prompt=10, completion=10, cached=0, cache_write=0, reasoning=0, cost_usd=0.0), "stop"


a.call = fake_call
tmp = tempfile.mkdtemp(prefix="repair-missing-", dir=os.path.join(HERE))
rel = os.path.relpath(tmp, a.REPO)
sys.argv = ["api_run.py", "0", "R1", "--model", "deepseek/deepseek-v4.1-flash", "--effort", "none",
            "--units", "int_pow,gray_code", "--mode", "batch", "--batch-size", "3", "--repair", "1",
            "--cap-scale", "2", "--cap-extra", "64", "--temperature", "0", "--seed", "0", "--run-dir", rel]
try:
    a.main()
    ind = json.load(open(os.path.join(tmp, "R1", "individual.json")))
    r = ind["results"]
    assert r["int_pow"]["passed"] == r["int_pow"]["total"] > 0, r["int_pow"]
    assert r["gray_code"]["passed"] == r["gray_code"]["total"] > 0, r["gray_code"]
    assert len(prompts) == 2 and prompts[1][0] == ["gray_code"] and "did not include" in prompts[1][1], prompts
    src = round(len(a.source_code(a.UNITS["gray_code"]) + "\n") / 3.5)
    assert prompts[1][2] == 2 * src + 64, (prompts[1][2], src)
    print("ok   a unit missing from the batch reply is ported in a repair call of its own (cap 2x+64) and passes")
finally:
    shutil.rmtree(tmp)
