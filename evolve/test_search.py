"""Checks for search.py; free, no model calls.
Run: uv run --no-project --with optuna python <path>/evolve/test_search.py"""
import importlib.util, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv = ["x"]
spec = importlib.util.spec_from_file_location("search", os.path.join(HERE, "search.py"))
s = importlib.util.module_from_spec(spec)
spec.loader.exec_module(s)

models = s.DEFAULT_MODELS

# Only models that accept temperature are in the search.
assert models and all(s.supports_temperature(m) for m in models), models
assert not any("claude" in m for m in s.MODELS), s.MODELS
print("ok   every model in the search accepts temperature:", ", ".join(models))

# Only runs made at temperature 0 rebuild into the study: Haiku's gen 6-7 runs and gen 8's runs
# at other temperatures are out; gen 8 T1 (DeepSeek at temperature 0) is in.
hist = s.history(models)
assert not any(k[0] <= 13 for k in hist), sorted(hist)   # gens 8-13 searched the old six units
for (gen, tid), (params, runs) in hist.items():
    assert all((r["genome"].get("settings_sent") or {}).get("temperature") == 0.0 for r in runs), (gen, tid)
    assert all(r["unit"] == "+".join(s.UNITS) for r in runs), (gen, tid)
    assert s.params_of(runs[0], models) == params
print("ok   only temperature-0 runs on the train units rebuild into the study:", sorted(hist))

# Train and test do not overlap, and the old six units are in train.
assert not set(s.UNITS) & set(s.TEST) and len(s.UNITS) == 26 and len(s.TEST) == 26, (len(s.UNITS), len(s.TEST))
assert s.UNITS[:6] == ["mcp_prompts", "codegen_py", "codegen_batch", "levenshtein", "Triangle", "parse_positive"]
print("ok   26 train units and 26 test units, no overlap")

st = s.build_study(seed=8, models=models)
t = st.ask()
p = s.suggest(t, models)
assert not any(k.startswith("temp_") for k in p), p
args = s.api_args(p)
i = args.index("--temperature")
assert args[i + 1] == "0.0" and args[args.index("--seed") + 1] == "0", args
assert args[args.index("--units") + 1] == ",".join(s.UNITS) and "--max-tokens" in args
print("ok   every run is sent at temperature 0 and seed 0:", " ".join(args))

# Three objectives: efficiency (max), cost (min), cases passed (max); length is not optimised.
from optuna.study import StudyDirection as D
assert st.directions == [D.MAXIMIZE, D.MINIMIZE, D.MAXIMIZE], st.directions
# Efficiency is correct code tokens over output tokens: unit a (300 tokens) passed every case, unit b
# (500 tokens) failed one, so 300 of 1,200 output tokens is 25%, whatever the input tokens; cost
# still counts the whole bill.
ind = {"kpis": {"agent_tokens": 5000, "code_tokens": 800, "source_tokens": 1000, "length_vs_rust": 0.8,
                "usage": {"prompt": 3800, "completion": 1200, "cost_usd": 0.002}},
       "results": {"a": {"passed": 3, "total": 3, "code_tokens": 300}, "b": {"passed": 0, "total": 1, "code_tokens": 500}}}
eff, usd, _, failed, cost = s.outcome(ind)
assert eff == 25.0 and abs(usd - 1000 * 0.002 / 300) < 1e-12 and failed == 0.25 and cost == 0.002, s.outcome(ind)
assert s.summarise([ind])[0] == [25.0, usd, 75.0]
# A unit with no file counts all its recorded cases as failed (gen 15 T8 scored 100% with 6/26 units).
gone = dict(ind, results={"levenshtein": {"compiles": False, "build_error": "missing from the reply"},
                          "Triangle": {"passed": s.SPLIT["cases"]["Triangle"], "total": s.SPLIT["cases"]["Triangle"], "code_tokens": 100}})
want = s.SPLIT["cases"]["Triangle"] / (s.SPLIT["cases"]["Triangle"] + s.SPLIT["cases"]["levenshtein"])
assert abs((1 - s.outcome(gone)[3]) - want) < 1e-12, (s.outcome(gone), want)
# Cost is per correct Mojo token; with none correct, per one token.
none = dict(ind, results={"b": {"passed": 0, "total": 1, "code_tokens": 500}})
assert s.outcome(none)[:2] == (0.0, 2.0), s.outcome(none)
a3 = s.api_args(p)
assert a3[a3.index("--cap-scale") + 1] == "2" and a3[a3.index("--cap-extra") + 1] == "64", a3
# A setup that passes fewer cases, with the same efficiency and cost, is off the front.
t.set_user_attr("gen", 99)
t.set_user_attr("id", "Tx")
st.tell(t, [50.0, 0.001, 80.0])
t2 = st.ask()
s.suggest(t2, models)
t2.set_user_attr("gen", 99)
t2.set_user_attr("id", "Ty")
st.tell(t2, [50.0, 0.001, 100.0])
front = {(x.user_attrs["gen"], x.user_attrs["id"]) for x in st.best_trials}
assert (99, "Ty") in front and (99, "Tx") not in front, front
print("ok   objectives: correct code/output tokens 25% for 300 of 1,200 (failing unit not counted), cost per correct Mojo token from the whole bill, cases passed, cap 2x+64; fewer passes is dominated")

# Provider routing: "price" becomes --sort price.
assert s.api_args(dict(p, sort="price"))[-2:] == ["--sort", "price"] and "--sort" not in s.api_args(dict(p, sort="default"))
print("ok   provider routing gene passes --sort price")

# C++ pack version: v2 passes the file alongside --pack-lang.
real = s.cpp_versions
s.cpp_versions = lambda: ["v1", "v2"]
st2 = s.build_study(seed=1, models=models)
for _ in range(30):
    q = s.suggest(st2.ask(), models)
    if q["pack_lang"]:
        break
assert q["pack_lang"] and q["cpp_pack"] in ("v1", "v2"), q
a2 = s.api_args(dict(q, cpp_pack="v2"))
assert "--pack-lang" in a2 and a2[a2.index("--pack-lang-file") + 1] == "cpp=evolve/knowledge/from-cpp.v2.md", a2
s.cpp_versions = real
print("ok   pack-version gene sends --pack-lang-file cpp=evolve/knowledge/from-cpp.v2.md")

# Cost estimate: 4x the median per-unit cost of the model in that mode, times the units, capped.
fake = [("m", "batch", 0.0001), ("m", "batch", 0.0002), ("m", "batch", 0.003), ("m", "single", 0.001)]
assert abs(s.cost_estimate("m", "batch", 26, fake) - 4 * 26 * 0.0002) < 1e-12, s.cost_estimate("m", "batch", 26, fake)
assert abs(s.cost_estimate("m", "single", 26, fake) - 4 * 26 * 0.001) < 1e-12
assert abs(s.cost_estimate("m", "new", 10, fake) - 4 * 10 * 0.0006) < 1e-12   # the model's median over both modes
assert abs(s.cost_estimate("other", "batch", 10, fake) - 4 * 10 * 0.004) < 1e-12 and s.cost_estimate("m", "batch", 10**6, fake) == s.MAX_RUN_USD
real = s.unit_costs()
assert real and all(c >= 0 for _, _, c in real), len(real)
print("ok   cost estimate is 4x the median per-unit cost in the same mode, times the units, at most", s.MAX_RUN_USD)

# Batch mode sends at most BATCH_SIZE units per call.
assert s.api_args(p)[s.api_args(p).index("--batch-size") + 1] == "3"
spec2 = importlib.util.spec_from_file_location("api_run", os.path.join(HERE, "api_run.py"))
ar = importlib.util.module_from_spec(spec2)
sys.argv = ["x"]
spec2.loader.exec_module(ar)
g, _ = ar.briefs(s.UNITS, "batch", False, 3)
assert all(len(x) <= 3 for x in g) and sum(len(x) for x in g) == len(s.UNITS) and len({ar.UNITS[n]["lang"] for x in g for n in x}) == 2
assert all(len({ar.UNITS[n]["lang"] for n in x}) == 1 for x in g)
print("ok   batch mode: 26 units go in", len(g), "calls of at most 3, never mixing languages")

# Parallel generation, with a fake run in place of api_run.py: setups overlap up to --parallel,
# every one is told, and spent plus reserved never passes the cap.
import json, shutil, tempfile, threading, time
tmp = tempfile.mkdtemp(prefix="evolve-search-test-")
shutil.copy(os.path.join(HERE, "openrouter_models.json"), tmp)
real_ev, real_run_one, real_costs = s.EV, s.run_one, s.unit_costs
s.EV = tmp
# Every setup is estimated at $0.02 (4 x 26 units x this per-unit cost).
s.unit_costs = lambda: [(m, md, 0.02 / (4 * len(s.UNITS))) for m in models for md in ("batch", "single")]
state = {"now": 0, "max": 0, "spent": 0.0}
lock = threading.Lock()


def fake_run_one(gen, rid, p, budget):
    with lock:
        state["now"] += 1
        state["max"] = max(state["max"], state["now"])
    time.sleep(0.5)
    with lock:
        state["now"] -= 1
        state["spent"] += 0.01
    ind = {"id": rid, "kpis": {"agent_tokens": 10000, "length_vs_rust": 1.2, "source_tokens": 1703, "usage": {"cost_usd": 0.01}},
           "results": {"u": {"passed": 1, "total": 1}}}
    return ind, None


s.run_one = fake_run_one
for args, want_max, want_told in ((["--budget-usd", "1"], 10, 10),   # the defaults: 10 setups, all at once
                                  (["--trials", "6", "--parallel", "3", "--budget-usd", "1"], 3, 6),
                                  (["--trials", "6", "--parallel", "6", "--budget-usd", "0.05"], 2, None)):
    state.update(now=0, max=0, spent=0.0)
    sys.argv = ["x"] + args
    t0 = time.time()
    s.main()
    took = time.time() - t0
    doc = json.load(open(os.path.join(tmp, "gen1", "search.json")))
    told = [x for x in doc["trials"] if "values" in x]
    skipped = [x for x in doc["trials"] if "skipped" in x]
    trials = int(args[args.index("--trials") + 1]) if "--trials" in args else 10
    assert state["max"] == want_max, (args, state)
    assert len(told) + len(skipped) == trials, doc["trials"]
    keys = [json.dumps(x["params"], sort_keys=True) for x in doc["trials"]]
    assert len(set(keys)) == len(keys), "a generation repeated a setup"
    if want_told:
        assert len(told) == want_told and took < trials * 0.5, (len(told), took)
    else:
        # Setups that did not fit waited for runs to finish: 4 ran ($0.04), then the 5th could not fit.
        assert len(told) == 4 and skipped and state["spent"] <= 0.05 + 1e-9, (state, len(told), len(skipped))
    shutil.rmtree(os.path.join(tmp, "gen1"))
print("ok   parallel: by default 10 distinct setups run at once; --parallel 3 caps it; a $0.05 cap at $0.02 reserved a setup runs 2 at once, 4 in all as runs finish, and skips the rest")
s.EV, s.run_one, s.unit_costs = real_ev, real_run_one, real_costs
shutil.rmtree(tmp)

# A model without temperature is refused before anything runs.
r = subprocess.run([sys.executable, os.path.join(HERE, "search.py"), "--dry-run", "--models", "anthropic/claude-haiku-5.5"],
                   capture_output=True, text=True)
assert r.returncode != 0 and "accept temperature" in r.stderr, (r.returncode, r.stderr[-300:])
print("ok   --models with a model that refuses temperature stops with an error")

# ---------------------------------------------------------------- swarm mode (--swarm)
# The swarm genes: context, contract style, repair rounds and the final agent, no batch mode;
# every swarm run goes at temperature 0 and seed 0.
st3 = s.build_swarm_study(seed=3, models=models)
q = s.suggest_swarm(st3.ask(), models)
assert {"context", "contract_style", "repair", "final_agent"} <= set(q) and "mode" not in q, q
sa = s.swarm_args(q, "extended_hi")
assert sa[sa.index("--slice") + 1] == "extended_hi" and sa[sa.index("--context") + 1] == q["context"], sa
assert sa[sa.index("--temperature") + 1] == "0.0" and sa[sa.index("--seed") + 1] == "0", sa
print("ok   --swarm suggests context, contract style, repair and final agent:", " ".join(sa))

# History rebuilds from swarm-gen*/ only, and a setup counts once both train slices have run.
tmp = tempfile.mkdtemp(prefix="evolve-swarm-test-")
shutil.copy(os.path.join(HERE, "openrouter_models.json"), tmp)
real_ev = s.EV
s.EV = tmp
genome = dict(model=models[0], effort=s.MODELS[models[0]][0], pack_core=False, pack_lang=False, cpp_pack=None, short=False,
              sort=None, rename=False, context="contract", contract_style="signatures", repair=1, final_agent=False,
              temperature=0.0, seed=0)


def swarm_ind(gen, rid, sl, passing, total, good, out, cost):
    d = os.path.join(tmp, f"swarm-gen{gen}", rid)
    os.makedirs(d)
    ind = dict(generation=gen, id=rid, slice=sl, genome=genome,
               kpis=dict(functions_passing=passing, functions=total, correct_tokens=good, output_tokens=out, cost_usd=cost,
                         failing_after_round=[total - passing]))
    json.dump(ind, open(os.path.join(d, "individual.json"), "w"))
    return ind


a1 = swarm_ind(1, "T1-extended_hi", "extended_hi", 10, 15, 900, 3000, 0.004)
a2 = swarm_ind(1, "T1-csv_parser", "csv_parser", 17, 17, 1100, 2000, 0.002)
swarm_ind(1, "T2-extended_hi", "extended_hi", 15, 15, 1000, 1000, 0.001)   # csv_parser never ran
os.makedirs(os.path.join(tmp, "gen1"))
json.dump({"individuals": [dict(ind, id="T1a", generation=1)]}, open(os.path.join(tmp, "gen1", "run.json"), "w"))
sh = s.swarm_history(models)
assert list(sh) == [(1, "T1")] and len(s.build_swarm_study(seed=1, models=models).trials) == 1, sh
print("ok   swarm history rebuilds from swarm-gen*/ only; a setup missing a train slice is left out")

# Objectives: [glued share max, USD per 1k correct tokens min, efficiency max], from the sums.
from optuna.study import StudyDirection as D
assert s.build_swarm_study(seed=1, models=models).directions == [D.MAXIMIZE, D.MINIMIZE, D.MAXIMIZE]
v = s.swarm_values([a1, a2])
assert abs(v[0] - 100 * 27 / 32) < 1e-9 and abs(v[1] - 1000 * 0.006 / 2000) < 1e-12 and abs(v[2] - 100 * 2000 / 5000) < 1e-9, v
print("ok   swarm objectives: 27/32 functions glued, $0.006 per 2,000 correct tokens, 2,000/5,000 efficiency")

# The pre-check: a setup under half the 26 units' cases never reaches the swarm; one with no
# recorded score is checked first; one over half runs both train slices.
calls = []
budgets = {"extended_hi": 0.01, "csv_parser": 0.01, "precheck": 0.01}


def fake_swarm(rid, sl, cap):
    calls.append(rid)
    return {"id": rid, "slice": sl}, None


real_score = s.unit_score
s.unit_score = lambda p, m: 0.3
runs, err = s.run_swarm_setup(9, 1, q, budgets, models, run_api=lambda *a: (_ for _ in ()).throw(AssertionError("no pre-check")),
                              run_swarm=fake_swarm)
assert runs == [] and err.startswith("pre-check") and not calls, (runs, err, calls)
s.unit_score = lambda p, m: None
pre = {"kpis": {"usage": {"cost_usd": 0.001}, "length_vs_rust": 1.0},
       "results": {"a": {"passed": 2, "total": 5, "code_tokens": 10}}}
runs, err = s.run_swarm_setup(9, 2, q, budgets, models, run_api=lambda rid, p, cap: (pre, None), run_swarm=fake_swarm)
assert runs == [] and "40.0%" in err and not calls, (runs, err)
pre["results"]["a"]["passed"] = 4
runs, err = s.run_swarm_setup(9, 3, q, budgets, models, run_api=lambda rid, p, cap: (pre, None), run_swarm=fake_swarm)
assert err is None and calls == ["T3-extended_hi", "T3-csv_parser"] and [r["slice"] for r in runs] == s.SWARM_TRAIN, (calls, runs)
s.unit_score = real_score
pq = s.precheck_params(q)
assert pq["mode"] == "batch" and pq["repair"] == 0 and "context" not in pq and s.base_of(pq) == s.base_of(q), pq
print("ok   pre-check: 30% recorded skips the swarm; none recorded runs the 26 units first (40% stops, 80% goes on to both slices)")

# The estimate: the first round's input and its output cap at list price, once more per repair
# round and for the final agent.
pin, pout = s.price(q["model"])
dry = {"input_tokens_est": 100000, "output_cap": 20000}
one = 100000 * pin + 20000 * pout
assert abs(s.swarm_estimate(dict(q, repair=2, final_agent=True), "extended_hi", dry) - 4 * one) < 1e-12
assert abs(s.swarm_estimate(dict(q, repair=0, final_agent=False), "extended_hi", dry) - one) < 1e-12
# Not clamped: a setup over MAX_SWARM_USD a slice is skipped, not run on a smaller budget.
assert s.swarm_estimate(dict(q, repair=2, final_agent=True), "extended_hi", {"input_tokens_est": 10**9, "output_cap": 0}) > s.MAX_SWARM_USD
print(f"ok   swarm estimate: ${one:.5f} a round for 100k in, 20k out on {q['model']}; x4 with 2 repairs and the final agent")

# holdout.py --swarm scores a swarm front on idf_parser only.
os.makedirs(os.path.join(tmp, "swarm-gen1"), exist_ok=True)
json.dump(dict(generation=1, trials=[dict(trial="T1", params=q), dict(trial="T2", params=dict(q, repair=0))],
               pareto_front=[dict(gen=1, id="T1"), dict(gen=1, id="T2")]), open(os.path.join(tmp, "swarm-gen1", "search.json"), "w"))
sys.argv = ["x"]
hspec = importlib.util.spec_from_file_location("holdout", os.path.join(HERE, "holdout.py"))
h = importlib.util.module_from_spec(hspec)
hspec.loader.exec_module(h)
h.HERE = tmp
jobs = h.swarm_jobs(h.swarm_setups(1))
assert [n for n, _, _ in jobs] == ["sg1T1", "sg1T2"] and {sl for _, _, sl in jobs} == {"idf_parser"}, jobs
assert "idf_parser" not in s.SWARM_TRAIN
print("ok   holdout.py --swarm runs a swarm front on idf_parser only, which the search never trains on")
s.EV = real_ev
shutil.rmtree(tmp)
