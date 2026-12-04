"""Checks for fill_search.py; free, no model calls, no server.
Run: uv run --no-project --with optuna python <path>/evolve/test_fill_search.py"""
import importlib.util, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv = ["x"]
spec = importlib.util.spec_from_file_location("fill_search", os.path.join(HERE, "fill_search.py"))
s = importlib.util.module_from_spec(spec)
spec.loader.exec_module(s)

# A body is correct only when it compiled and every recorded case replayed; a skip or a crash is not.
rp = {"F1": {"status": "pass"}, "F2": {"status": "fail"}, "F3": {"status": "skip"}, "F4": {"status": "pass"}}
values, stat = s.score(["F1", "F2", "F3", "F4"], ["F1", "F2", "F3"], rp, 8.0)
assert values == [0.25, 0.75, 2.0], values
assert stat == {"F1": "pass", "F2": "fail", "F3": "skip", "F4": "not compiled"}, stat
print("ok   a stored pass does not count for a body that did not compile")

# Dev and test never share a file, and both hold something.
count = {"a.cc": 80, "b.cc": 30, "c.cc": 20, "d.cc": 10}
assert s.split(count) == {"a.cc"} == s.split(dict(reversed(count.items())))
d, t = s.functions(0, False), s.functions(0, True)
assert d and t and not set(d) & set(t), (len(d), len(t))
print(f"ok   {len(d)} dev and {len(t)} test functions, no overlap")

# A run made with a model that is not served now, or on part of the functions, does not enter the study.
assert all(i["set"] == "dev" and i["params"]["model"] in ("base",) for i in s.history(["base"]))
print("ok   history keeps full dev runs only")

study_space = s.dist(["base", "ft"])
assert set(study_space) == {"model", "ctx", "repair", "idioms", "errors", "keep_best"}
print("ok   no sampling temperature and no drafter in the search space")

for label, change in s.EACH.items():
    assert set(change) <= set(s.BASE), label
assert s.setup_args(dict(s.BASE, model="base")) == "--ctx trim --idioms current --errors-shown 12"
assert s.setup_args(dict(s.BASE, errors=1, keep_best=True, raw=True)).endswith("--errors-shown 1 --keep-best --raw")
print("ok   every one-at-a-time change is a known setting:", ", ".join(s.EACH))
