"""Optuna search over the evolve genes: multi-objective TPE (MOTPE).

Each generation asks the sampler for --trials setups, runs each one --samples times through
api_run.py (in WSL, where Mojo is), and tells the sampler the mean objectives (owner, 2026-11-27):
  maximise  efficiency: correct Mojo code tokens / LLM output tokens (%); 100% = the model output only
            code, all of it correct (a unit counts when it passed every case).
            Output tokens include reasoning and every repair round; code is the final files.
  minimise  USD per 1,000 correct Mojo code tokens (input and output tokens, as billed)
  maximise  cases passed (%)
Until gen 14, efficiency was source tokens / all LLM tokens and a setup had to pass every case to
reach the front; on the 26 train units no setup did, so cases passed became an objective.
Length (code tokens / source tokens) is recorded with each setup but not optimised (owner, 2026-11-26). The study is rebuilt each time from evolve/gen*/run.json, so hand-picked runs on the same
units (gens 6 and 7) seed it and nothing but the run files holds state.

Run on Windows (Optuna from uv's cache; api_run.py goes through WSL):
  uv run --no-project --with optuna python \\\\wsl.localhost\\Ubuntu-24.04\\home\\bart\\github\\mojo-anything\\evolve\\search.py --dry-run
"""
import argparse, glob, json, os, re, statistics, subprocess, sys
from concurrent.futures import FIRST_COMPLETED, ThreadPoolExecutor, wait

import optuna
from optuna.distributions import CategoricalDistribution
from optuna.trial import TrialState

EV = os.path.dirname(os.path.abspath(__file__))
# Train units (scored by the search) and test units (scored only on a final front, by holdout.py),
# from split.json. Gens 8-13 searched the first six alone; their winner passed 35 of 46 unseen C++
# units, so from gen 14 the search trains on 26 units and history before it does not rebuild.
SPLIT = json.load(open(os.path.join(EV, "split.json"), encoding="utf-8"))
UNITS, TEST = SPLIT["train"], SPLIT["test"]
CAP_SCALE, CAP_EXTRA = 2, 64   # output cap per call: 2x its source tokens + 64 (owner, 2026-11-27)
BATCH_SIZE = 3   # batch mode: at most this many units of one language per call, as gens 8-13 sent
MAX_RUN_USD = 0.30   # no run is reserved or allowed more than this
MAX_TOKENS = 8000
# Models in the search and the efforts each may take (from OpenRouter's metadata, capped at medium:
# higher efforts ran into the output cap in gen 5). Only models that accept `temperature` (the
# owner's rule from 2026-11-26): every call goes at temperature 0 and seed 0, so a setup's result
# is repeatable instead of a draw. Haiku and Sonnet 5.5 accept neither on OpenRouter, and their
# repeats differed (gen 6 A1 against gen 7 R1a-c, identical prompts).
MODELS = {
    "deepseek/deepseek-v4.1-flash": ["none", "low"],
    "tencent/hy4": ["none", "low"],
    "minimax/minimax-m3.1-flash": ["low"],
}
DEFAULT_MODELS = list(MODELS)
TEMPERATURE, SEED = 0.0, 0
# OpenRouter provider routing: its default balances price and uptime; "price" takes the cheapest
# provider first. Identical DeepSeek calls cost $0.00005-0.0006 by provider (gen 5 T6 replays).
SORTS = ["default", "price"]
# C++ pack versions: v2 is GEPA's winner (gepa_cpp.py), a gene only once its file exists.
CPP_V2 = "from-cpp.v2.md"


def cpp_versions():
    return ["v1", "v2"] if os.path.exists(os.path.join(EV, "knowledge", CPP_V2)) else ["v1"]
WSL = ["wsl", "-d", "Ubuntu-24.04", "--", "/home/bart/bin/ma"]


def supports_temperature(model):
    try:
        data = json.load(open(os.path.join(EV, "openrouter_models.json"), encoding="utf-8"))
        data = data.get("data", data)
        return any(d["id"] == model and "temperature" in d.get("supported_parameters", []) for d in data)
    except (OSError, ValueError):
        return False


def short(model):
    return model.split("/")[1].split("-")[0]   # claude, deepseek, hy4, minimax


def suggest(trial, models):
    """The genes; effort is conditional on the model. Temperature and seed are fixed at 0."""
    p = {"model": trial.suggest_categorical("model", models)}
    m = p["model"]
    p[f"effort_{short(m)}"] = trial.suggest_categorical(f"effort_{short(m)}", MODELS[m]) if len(MODELS[m]) > 1 else MODELS[m][0]
    for k in ("pack_core", "pack_lang", "short", "rename"):
        p[k] = trial.suggest_categorical(k, [False, True])
    p["repair"] = trial.suggest_categorical("repair", [0, 1, 2])
    p["mode"] = trial.suggest_categorical("mode", ["batch", "single"])
    p["sort"] = trial.suggest_categorical("sort", SORTS)
    if p["pack_lang"] and len(cpp_versions()) > 1:
        p["cpp_pack"] = trial.suggest_categorical("cpp_pack", cpp_versions())
    return p


def distributions(params, models):
    d = {"model": CategoricalDistribution(models)}
    m = params["model"]
    if len(MODELS[m]) > 1:
        d[f"effort_{short(m)}"] = CategoricalDistribution(MODELS[m])
    for k in ("pack_core", "pack_lang", "short", "rename"):
        d[k] = CategoricalDistribution([False, True])
    d["repair"] = CategoricalDistribution([0, 1, 2])
    d["mode"] = CategoricalDistribution(["batch", "single"])
    d["sort"] = CategoricalDistribution(SORTS)
    if len(cpp_versions()) > 1:
        d["cpp_pack"] = CategoricalDistribution(cpp_versions())
    return {k: v for k, v in d.items() if k in params}


def params_of(ind, models):
    """The search parameters of a recorded run, or None when it lies outside the search space."""
    g = ind.get("genome") or {}
    m = g.get("model")
    if (g.get("agent") != "openrouter" or m not in models or ind.get("unit") != "+".join(UNITS)
            or g.get("max_tokens") != MAX_TOKENS or g.get("batch_size") not in (None, BATCH_SIZE) or (g.get("cap_scale"), g.get("cap_extra")) != (CAP_SCALE, CAP_EXTRA) or g.get("effort") not in MODELS[m] or g.get("repair") not in (0, 1, 2)
            or not g.get("rules", True) or g.get("structured")):
        return None
    p = {"model": m}
    if len(MODELS[m]) > 1:
        p[f"effort_{short(m)}"] = g["effort"]
    p.update(pack_core=bool(g.get("pack_core")), pack_lang=bool(g.get("pack_lang")), short=bool(g.get("short_rules")),
             rename=bool(g.get("rename")),   # the placeholder-name gene (2026-11-29); earlier runs had none
             repair=g["repair"], mode="batch" if g.get("batch", 1) > 1 else "single")
    # Only runs made at temperature 0 belong to this search; a seed, when sent, must be SEED.
    sent = g.get("settings_sent") or {}
    if set(sent) - {"temperature", "seed"} or sent.get("temperature") != TEMPERATURE or sent.get("seed", SEED) != SEED:
        return None
    prov = g.get("provider") or {}
    if prov.get("max_price") is not None or prov.get("sort") not in (None, "price"):
        return None
    p["sort"] = prov.get("sort") or "default"
    if p["pack_lang"] and len(cpp_versions()) > 1:
        p["cpp_pack"] = "v2" if any(x["name"] == CPP_V2 for x in g.get("packs") or []) else "v1"
    return p


def outcome(ind):
    """(efficiency %, USD per 1k correct Mojo tokens, length, share of cases failed, cost) of one run.
    Code tokens are counted as characters / 3.5 (eval_cpp.py, eval.py); output tokens as the
    provider billed them, so 100% is approximate."""
    k = ind["kpis"]
    passed = sum(r.get("passed") or 0 for r in ind["results"].values())
    # Every unit counts all its recorded cases: one with no file or no build has no "total", and gen
    # 15 T8 scored 100% with 6 of 26 units correct when those dropped out of the sum.
    total = sum(SPLIT.get("cases", {}).get(n) or r.get("total") or 0 for n, r in ind["results"].items()) or 1
    cost = (k.get("usage") or {}).get("cost_usd") or 0.0
    out = (k.get("usage") or {}).get("completion") or 0
    # Only correct code counts (owner, 2026-11-27): units that passed every case.
    good = sum(r.get("code_tokens") or 0 for r in ind["results"].values() if r.get("total") and r.get("passed") == r.get("total"))
    # With no correct code, cost is taken per one token: a run that ported nothing is the dearest.
    return (100 * good / out if out else 0.0, 1000 * cost / max(good, 1), k["length_vs_rust"], 1 - passed / total, cost)


def summarise(runs):
    o = [outcome(i) for i in runs]
    """(objectives, failed share, length): length is reported, not optimised."""
    values = [statistics.mean(x[0] for x in o), statistics.mean(x[1] for x in o), 100 * (1 - statistics.mean(x[3] for x in o))]
    return values, statistics.mean(x[3] for x in o), statistics.mean(x[2] for x in o)


def history(models):
    """Recorded runs in the search space, grouped into trials: a search run's samples (T<n><letter>)
    form one trial; every other run is a trial of its own."""
    groups = {}
    for f in sorted(glob.glob(os.path.join(EV, "gen*", "run.json"))):
        for ind in json.load(open(f, encoding="utf-8"))["individuals"]:
            p = params_of(ind, models)
            if p is None:
                continue
            m = re.fullmatch(r"(T\d+)[a-z]", ind["id"])
            key = (ind["generation"], m.group(1) if m else ind["id"])
            groups.setdefault(key, (p, []))[1].append(ind)
    return groups


def build_study(seed, models):
    sampler = optuna.samplers.TPESampler(seed=seed, multivariate=True, group=True, n_startup_trials=8,
                                         constant_liar=True)
    study = optuna.create_study(directions=["maximize", "minimize", "maximize"], sampler=sampler)
    for (gen, tid), (p, runs) in sorted(history(models).items()):
        values, failed, _ = summarise(runs)
        study.add_trial(optuna.trial.create_trial(
            params=p, distributions=distributions(p, models), values=values,
            user_attrs={"failed_share": failed, "gen": gen, "id": tid, "samples": len(runs)}))
    return study


def unit_costs():
    """(model, mode, USD per unit) of every recorded OpenRouter run, on any unit set (gens and holdout)."""
    out = []
    for f in glob.glob(os.path.join(EV, "gen*", "run.json")) + glob.glob(os.path.join(EV, "holdout", "*", "run.json")) + glob.glob(os.path.join(EV, "holdout", "*", "*", "run.json")):
        for ind in json.load(open(f, encoding="utf-8"))["individuals"]:
            g, n = ind.get("genome") or {}, len(ind.get("results") or {})
            cost = ((ind.get("kpis") or {}).get("usage") or {}).get("cost_usd")
            if g.get("agent") == "openrouter" and n and cost is not None:
                out.append((g.get("model"), "batch" if g.get("batch", 1) > 1 else "single", cost / n))
    return out


def cost_estimate(model, mode, n_units, costs=None):
    """What one run may spend: 4x the median per-unit cost of this model in this mode (the model's
    median when the mode is new to it; 0.4 cents a unit when never run) times the units, at most
    MAX_RUN_USD. It is reserved while the run is in flight and passed to api_run.py as the run's own
    cap, so the generation cap holds. Per unit, because the unit set grew from 6 to 26 in gen 14.
    (Before gen 12, 1.2x the dearest run reserved $0.03 for $0.001 DeepSeek runs and skipped setups.)"""
    costs = unit_costs() if costs is None else costs
    seen = [c for m, md, c in costs if m == model and md == mode] or [c for m, _, c in costs if m == model]
    return min(MAX_RUN_USD, 4 * n_units * (statistics.median(seen) if seen else 0.004))


def api_args(p):
    m = p["model"]
    a = ["--model", m, "--effort", p.get(f"effort_{short(m)}", MODELS[m][0]), "--units", ",".join(UNITS),
         "--mode", p["mode"], "--batch-size", str(BATCH_SIZE), "--repair", str(p["repair"]), "--max-tokens", str(MAX_TOKENS),
         "--cap-scale", str(CAP_SCALE), "--cap-extra", str(CAP_EXTRA)]
    a += ["--pack-core"] * p["pack_core"] + ["--pack-lang"] * p["pack_lang"] + ["--short"] * p["short"]
    a += ["--rename"] * p.get("rename", False)
    a += ["--temperature", str(TEMPERATURE), "--seed", str(SEED)]
    if p.get("cpp_pack") == "v2":
        a += ["--pack-lang-file", f"cpp=evolve/knowledge/{CPP_V2}"]
    if p.get("sort", "default") != "default":
        a += ["--sort", p["sort"]]
    return a


def run_one(gen, rid, p, budget, run_dir=None):
    """`run_dir` (relative to the repo): where api_run.py writes instead of evolve/gen<gen>/ (the
    swarm pre-checks go to evolve/swarm-gen<gen>/)."""
    cmd = "python3 evolve/api_run.py " + " ".join([str(gen), rid] + api_args(p) + ["--budget-usd", f"{budget:.4f}"] +
                                                  (["--run-dir", run_dir] if run_dir else []))
    out = subprocess.run(WSL + [cmd], capture_output=True, text=True, encoding="utf-8", errors="replace")
    try:
        json.loads((out.stdout.strip().splitlines() or [""])[-1])
    except json.JSONDecodeError:
        return None, (out.stdout + out.stderr)[-500:]
    base = os.path.join(api_root(), run_dir.replace("/", os.sep)) if run_dir else os.path.join(EV, f"gen{gen}")
    own = os.path.join(base, rid, "individual.json")
    if os.path.exists(own):
        return json.load(open(own, encoding="utf-8")), None
    doc = json.load(open(os.path.join(base, "run.json"), encoding="utf-8"))
    return next(i for i in doc["individuals"] if i["id"] == rid), None


def run_setup(gen, n, p, samples, budget):
    """All samples of one setup, one after another (a worker thread). Returns (runs, error)."""
    runs, err = [], None
    for k in range(samples):
        ind, err = run_one(gen, f"T{n}{'abcdefgh'[k]}", p, budget)
        if ind is None:
            break
        runs.append(ind)
    return runs, err


# ---------------------------------------------------------------- swarm mode (--swarm)
# The EnergyPlus swarm benchmark (evolve/swarm/, spec 2026-11-29-energyplus-swarm-benchmark-design):
# a setup ports every function of a slice at once (swarm.py) and is scored on the two train slices;
# idf_parser is held out (holdout.py --swarm). Objectives: the share of functions passing glued
# (max), USD per 1k correct Mojo tokens (min), efficiency, correct tokens over output tokens (max).
SWARM_TRAIN = ["extended_hi", "csv_parser"]
SWARM_TEST = "idf_parser"
CONTEXTS = ["contract", "contract+callees", "contract+callees+callers"]
STYLES = ["signatures", "summary"]
PRECHECK_SHARE = 0.5   # a setup reaches the swarm only after passing half the 26 units' cases
MAX_SWARM_USD = 0.30   # no swarm run (one slice) is reserved or allowed more than this
BASE = ("model", "effort", "pack_core", "pack_lang", "short", "rename", "sort", "cpp_pack")


def suggest_swarm(trial, models):
    """The swarm genes: today's model, effort, packs, short, rename and routing, then context,
    contract style, repair rounds and the final agent."""
    p = {"model": trial.suggest_categorical("model", models)}
    m = p["model"]
    if len(MODELS[m]) > 1:
        p[f"effort_{short(m)}"] = trial.suggest_categorical(f"effort_{short(m)}", MODELS[m])
    for k in ("pack_core", "pack_lang", "short", "rename"):
        p[k] = trial.suggest_categorical(k, [False, True])
    p["sort"] = trial.suggest_categorical("sort", SORTS)
    if p["pack_lang"] and len(cpp_versions()) > 1:
        p["cpp_pack"] = trial.suggest_categorical("cpp_pack", cpp_versions())
    p["context"] = trial.suggest_categorical("context", CONTEXTS)
    p["contract_style"] = trial.suggest_categorical("contract_style", STYLES)
    p["repair"] = trial.suggest_categorical("repair", [0, 1, 2])
    p["final_agent"] = trial.suggest_categorical("final_agent", [False, True])
    return p


def distributions_swarm(params, models):
    d = {"model": CategoricalDistribution(models)}
    m = params["model"]
    if len(MODELS[m]) > 1:
        d[f"effort_{short(m)}"] = CategoricalDistribution(MODELS[m])
    for k in ("pack_core", "pack_lang", "short", "rename", "final_agent"):
        d[k] = CategoricalDistribution([False, True])
    d["sort"] = CategoricalDistribution(SORTS)
    if len(cpp_versions()) > 1:
        d["cpp_pack"] = CategoricalDistribution(cpp_versions())
    d["context"] = CategoricalDistribution(CONTEXTS)
    d["contract_style"] = CategoricalDistribution(STYLES)
    d["repair"] = CategoricalDistribution([0, 1, 2])
    return {k: v for k, v in d.items() if k in params}


def swarm_params_of(ind, models):
    """The swarm parameters of a recorded swarm.py run, or None outside the search space."""
    g = ind.get("genome") or {}
    m = g.get("model")
    if (m not in models or g.get("effort") not in MODELS[m] or g.get("temperature") != TEMPERATURE or g.get("seed") != SEED
            or g.get("context") not in CONTEXTS or g.get("contract_style") not in STYLES or g.get("repair") not in (0, 1, 2)
            or (g.get("sort") or "default") not in SORTS):
        return None
    p = {"model": m}
    if len(MODELS[m]) > 1:
        p[f"effort_{short(m)}"] = g["effort"]
    p.update(pack_core=bool(g.get("pack_core")), pack_lang=bool(g.get("pack_lang")), short=bool(g.get("short")),
             rename=bool(g.get("rename")), sort=g.get("sort") or "default")
    if p["pack_lang"] and len(cpp_versions()) > 1:
        p["cpp_pack"] = "v2" if g.get("cpp_pack") == CPP_V2 else "v1"
    p.update(context=g["context"], contract_style=g["contract_style"], repair=g["repair"], final_agent=bool(g.get("final_agent")))
    return p


def swarm_history(models, slices=None):
    """Recorded swarm setups: a setup T<n> of swarm-gen<g> is its runs T<n>-<slice>, one per train
    slice; only setups with every train slice count."""
    slices = slices or SWARM_TRAIN
    groups = {}
    for f in sorted(glob.glob(os.path.join(EV, "swarm-gen*", "*", "individual.json"))):
        ind = json.load(open(f, encoding="utf-8"))
        m = re.fullmatch(r"(T\d+)-(\w+)", ind.get("id", ""))
        if not m or ind.get("slice") not in slices:
            continue
        p = swarm_params_of(ind, models)
        if p is None:
            continue
        groups.setdefault((ind["generation"], m.group(1)), (p, {}))[1][ind["slice"]] = ind
    return {k: (p, [runs[s] for s in slices]) for k, (p, runs) in groups.items() if set(runs) >= set(slices)}


def swarm_values(runs):
    """[glued share %, USD per 1k correct Mojo tokens, efficiency %] over a setup's slices, from
    their sums: functions passing over functions, the whole bill over correct tokens (per one token
    when none is correct), correct tokens over output tokens."""
    k = [r["kpis"] for r in runs]
    passing, total = sum(x["functions_passing"] for x in k), sum(x["functions"] for x in k)
    good, out, cost = sum(x["correct_tokens"] for x in k), sum(x["output_tokens"] for x in k), sum(x["cost_usd"] for x in k)
    return [100 * passing / max(total, 1), 1000 * cost / max(good, 1), 100 * good / out if out else 0.0]


def build_swarm_study(seed, models):
    sampler = optuna.samplers.TPESampler(seed=seed, multivariate=True, group=True, n_startup_trials=8, constant_liar=True)
    study = optuna.create_study(directions=["maximize", "minimize", "maximize"], sampler=sampler)
    for (gen, tid), (p, runs) in sorted(swarm_history(models).items()):
        study.add_trial(optuna.trial.create_trial(params=p, distributions=distributions_swarm(p, models),
                                                  values=swarm_values(runs), user_attrs={"gen": gen, "id": tid}))
    return study


def base_of(p):
    """The genes a swarm setup shares with a 26-unit setup."""
    m = p["model"]
    b = dict(model=m, effort=p.get(f"effort_{short(m)}", MODELS[m][0]), pack_core=p["pack_core"], pack_lang=p["pack_lang"],
             short=p["short"], rename=p.get("rename", False), sort=p.get("sort", "default"),
             cpp_pack=p.get("cpp_pack", "v1") if p["pack_lang"] else None)
    return tuple(b[k] for k in BASE)


def unit_score(p, models):
    """The best share of the 26 units' cases a setup with these base genes passed (any mode and
    repair), from the generations and the swarm pre-checks; None when none ran."""
    shares = [1 - summarise(runs)[1] for q, runs in history(models).values() if base_of(q) == base_of(p)]
    for f in glob.glob(os.path.join(EV, "swarm-gen*", "P*", "individual.json")):
        ind = json.load(open(f, encoding="utf-8"))
        q = params_of(ind, models)
        if q is not None and base_of(q) == base_of(p):
            shares.append(1 - outcome(ind)[3])
    return max(shares) if shares else None


def precheck_params(p):
    """The 26-unit setup that pre-checks a swarm setup: its base genes, batch mode, no repair."""
    q = {k: v for k, v in p.items() if k in ("model", "pack_core", "pack_lang", "short", "rename", "sort", "cpp_pack")
         or k.startswith("effort_")}
    return dict(q, mode="batch", repair=0)


def swarm_args(p, slice_):
    m = p["model"]
    a = ["--slice", slice_, "--model", m, "--effort", p.get(f"effort_{short(m)}", MODELS[m][0]), "--context", p["context"],
         "--contract-style", p["contract_style"], "--repair", str(p["repair"]), "--temperature", str(TEMPERATURE),
         "--seed", str(SEED)]
    a += ["--pack-core"] * p["pack_core"] + ["--pack-lang"] * p["pack_lang"] + ["--short"] * p["short"]
    a += ["--rename"] * p.get("rename", False) + ["--final-agent"] * p.get("final_agent", False)
    if p.get("cpp_pack") == "v2" and p["pack_lang"]:
        a += ["--pack-lang-file", f"evolve/knowledge/{CPP_V2}"]
    if p.get("sort", "default") != "default":
        a += ["--sort", p["sort"]]
    return a


def price(model):
    data = json.load(open(os.path.join(EV, "openrouter_models.json"), encoding="utf-8"))
    d = next(x for x in data.get("data", data) if x["id"] == model)
    return float(d["pricing"]["prompt"]), float(d["pricing"]["completion"])


_DRY = {}


def swarm_estimate(p, slice_, dry=None):
    """What one swarm run may spend: the first round's input tokens and its whole output cap at the
    model's list price, again for every repair round, and once more for the final agent; at most
    not capped: a setup estimated above MAX_SWARM_USD a slice is skipped, since a round already
    in flight cannot be stopped at a cap. Output caps bound the reply, so this overstates a run
    that stops early."""
    key = (slice_, p["context"], p["contract_style"], p["pack_core"], p["pack_lang"], p.get("cpp_pack"), p["short"], p.get("rename"))
    if dry is None:
        if key not in _DRY:
            cmd = "python3 evolve/swarm/swarm.py 0 dry " + " ".join(swarm_args(p, slice_)) + " --dry-run"
            out = subprocess.run(WSL + [cmd], capture_output=True, text=True, encoding="utf-8", errors="replace")
            _DRY[key] = json.loads(out.stdout.strip().splitlines()[-1])
        dry = _DRY[key]
    pin, pout = price(p["model"])
    one = dry["input_tokens_est"] * pin + dry["output_cap"] * pout
    return one * (1 + p["repair"] + (1 if p.get("final_agent") else 0))


def run_swarm_setup(gen, n, p, budgets, models, run_api=None, run_swarm=None):
    """A swarm setup: the 26-unit pre-check when none is recorded, then one swarm run per train
    slice. Returns (runs, error); a setup under PRECHECK_SHARE returns no runs."""
    run_api = run_api or (lambda rid, q, cap: run_one(gen, rid, q, cap, run_dir=f"evolve/swarm-gen{gen}"))
    run_swarm = run_swarm or (lambda rid, sl, cap: swarm_run_one(gen, rid, p, sl, cap))
    share = unit_score(p, models)
    if share is None:
        ind, err = run_api(f"P{n}", precheck_params(p), budgets["precheck"])
        if ind is None:
            return [], f"pre-check failed: {err}"
        share = 1 - outcome(ind)[3]
    if share < PRECHECK_SHARE:
        return [], f"pre-check: {100 * share:.1f}% of the 26 units' cases, under {100 * PRECHECK_SHARE:.0f}%"
    runs = []
    for sl in SWARM_TRAIN:
        ind, err = run_swarm(f"T{n}-{sl}", sl, budgets[sl])
        if ind is None:
            return runs, err
        runs.append(ind)
    return runs, None


def swarm_run_one(gen, rid, p, slice_, budget, run_dir=None):
    run_dir = run_dir or f"evolve/swarm-gen{gen}"
    cmd = "python3 evolve/swarm/swarm.py " + " ".join([str(gen), rid] + swarm_args(p, slice_) +
                                                       ["--budget-usd", f"{budget:.4f}", "--run-dir", run_dir])
    out = subprocess.run(WSL + [cmd], capture_output=True, text=True, encoding="utf-8", errors="replace")
    own = os.path.join(api_root(), run_dir.replace("/", os.sep), rid, "individual.json")
    if os.path.exists(own):
        return json.load(open(own, encoding="utf-8")), None
    return None, (out.stdout + out.stderr)[-500:]


def api_root():
    return os.path.dirname(EV)


def next_swarm_gen():
    gens = [int(m.group(1)) for d in glob.glob(os.path.join(EV, "swarm-gen*"))
            if (m := re.fullmatch(r"swarm-gen(\d+)", os.path.basename(d)))]
    return max(gens, default=0) + 1


def swarm_main(o, models):
    """One generation of the swarm search, as main() runs the 26-unit one: setups in parallel,
    estimates reserved while they run, the generation's cap held."""
    for _ in range(o.gens):
        gen = next_swarm_gen()
        study = build_swarm_study(seed=gen, models=models)
        seen = {json.dumps(p, sort_keys=True) for p, _ in swarm_history(models).values()}
        print(f"swarm gen {gen}: {len(study.trials)} recorded setups; seed {gen}", flush=True)
        spent, reserved, log, pending, total_est = 0.0, 0.0, [], {}, 0.0
        costs = unit_costs()
        pool = ThreadPoolExecutor(max_workers=max(1, o.parallel))
        for n in range(1, o.trials + 1):
            for _ in range(200):
                trial = study.ask()
                p = suggest_swarm(trial, models)
                key = json.dumps(p, sort_keys=True)
                if key not in seen:
                    break
                study.tell(trial, state=TrialState.PRUNED)
            else:
                break
            seen.add(key)
            trial.set_user_attr("gen", gen)
            trial.set_user_attr("id", f"T{n}")
            share = unit_score(p, models)
            budgets = {sl: swarm_estimate(p, sl) for sl in SWARM_TRAIN}
            budgets["precheck"] = cost_estimate(p["model"], "batch", len(UNITS), costs) if share is None else 0.0
            est = sum(budgets.values())
            line = dict(trial=f"T{n}", params=p, units_share=None if share is None else round(share, 4),
                        estimate_usd=round(est, 4), estimate_by_part={k: round(v, 4) for k, v in budgets.items()})
            if any(budgets[sl] > MAX_SWARM_USD for sl in SWARM_TRAIN):
                line["skipped"] = f"estimated above ${MAX_SWARM_USD} a slice"
                study.tell(trial, state=TrialState.PRUNED)
                print(json.dumps(line), flush=True)
                log.append(line)
                continue
            if share is not None and share < PRECHECK_SHARE:
                line["skipped"] = f"pre-check: {100 * share:.1f}% of the 26 units' cases"
                study.tell(trial, state=TrialState.PRUNED)
                print(json.dumps(line), flush=True)
                log.append(line)
                continue
            total_est += est
            if o.dry_run:
                print(json.dumps(line), flush=True)
                continue
            if spent + reserved + est > o.budget_usd:
                study.tell(trial, state=TrialState.PRUNED)
                line["skipped"] = f"would pass the generation cap ({spent:.4f} spent, {reserved:.4f} running, of {o.budget_usd})"
                print(json.dumps(line), flush=True)
                log.append(line)
                continue
            reserved += est
            pending[pool.submit(run_swarm_setup, gen, n, p, budgets, models)] = (trial, line, est)
        if o.dry_run:
            print(json.dumps(dict(swarm_generation=gen, estimate_usd=round(total_est, 4), budget_usd=o.budget_usd)), flush=True)
            return
        while pending:
            done, _ = wait(pending, return_when=FIRST_COMPLETED)
            for f in done:
                trial, line, est = pending.pop(f)
                reserved -= est
                runs, err = f.result()
                spent += sum(r["kpis"]["cost_usd"] for r in runs)
                pre = os.path.join(EV, f"swarm-gen{gen}", f"P{line['trial'][1:]}", "individual.json")
                if os.path.exists(pre):
                    spent += outcome(json.load(open(pre, encoding="utf-8")))[4]
                if len(runs) < len(SWARM_TRAIN):
                    study.tell(trial, state=TrialState.PRUNED if err and err.startswith("pre-check") else TrialState.FAIL)
                    line["error"] = err
                else:
                    values = swarm_values(runs)
                    study.tell(trial, values)
                    line.update(values=[round(v, 4) for v in values], cost_usd=round(sum(r["kpis"]["cost_usd"] for r in runs), 5),
                                failing_after_round={r["slice"]: r["kpis"]["failing_after_round"] for r in runs})
                print(json.dumps(line), flush=True)
                log.append(line)
        pool.shutdown()
        front = [dict(gen=t.user_attrs.get("gen", gen), id=t.user_attrs.get("id"), params=t.params, values=t.values)
                 for t in study.best_trials]
        os.makedirs(os.path.join(EV, f"swarm-gen{gen}"), exist_ok=True)
        json.dump(dict(generation=gen, spent_usd=round(spent, 5), trials=log, pareto_front=front),
                  open(os.path.join(EV, f"swarm-gen{gen}", "search.json"), "w", encoding="utf-8", newline="\n"), indent=2, default=str)
        print(json.dumps(dict(swarm_generation=gen, spent_usd=round(spent, 5), front=len(front))), flush=True)


def next_gen():
    gens = [int(m.group(1)) for d in glob.glob(os.path.join(EV, "gen*")) if (m := re.fullmatch(r"gen(\d+)", os.path.basename(d)))]
    return max(gens, default=0) + 1


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--gens", type=int, default=1, help="generations to run")
    ap.add_argument("--trials", type=int, default=10, help="distinct setups per generation")
    ap.add_argument("--samples", type=int, default=1, help="runs per setup (1: temperature 0 makes a run repeatable)")
    ap.add_argument("--budget-usd", type=float, default=0.20, help="spending cap per generation")
    ap.add_argument("--models", default=",".join(DEFAULT_MODELS), help="comma-separated; any of " + ", ".join(MODELS))
    ap.add_argument("--parallel", type=int, default=10, help="setups running at once (each builds its units one at a time)")
    ap.add_argument("--dry-run", action="store_true", help="print the setups the next generation would run; no calls")
    ap.add_argument("--swarm", action="store_true", help="search the swarm genes on the EnergyPlus slices (evolve/swarm/)")
    o = ap.parse_args()
    models = o.models.split(",")
    for m in models:
        if m not in MODELS or not supports_temperature(m):
            sys.exit(f"{m}: only models that accept temperature run (OpenRouter metadata); allowed: {', '.join(MODELS)}")
    optuna.logging.set_verbosity(optuna.logging.WARNING)
    if o.swarm:
        return swarm_main(o, models)
    for _ in range(o.gens):
        gen = next_gen()
        study = build_study(seed=gen, models=models)
        groups = history(models)
        full = [t for t in study.trials if t.values and t.values[2] >= 100]
        print(f"gen {gen}: {len(study.trials)} recorded setups in the space, {len(full)} passing every case; seed {gen}", flush=True)
        spent, reserved, log, pending, n, held = 0.0, 0.0, [], {}, 0, None
        seen = {json.dumps(p, sort_keys=True) for p, _ in groups.values()}
        costs = unit_costs()
        # Up to --parallel setups run at once. The sampler is asked and told only on this thread;
        # a setup's estimated cost is reserved while it runs, so the cap holds with runs in flight.
        pool = ThreadPoolExecutor(max_workers=max(1, o.parallel))
        while n < o.trials or pending or held:
            while (held or n < o.trials) and len(pending) < max(1, o.parallel):
                if held:
                    trial, p, line, one, est = held
                    held = None
                    if spent + reserved + est > o.budget_usd and pending:
                        held = trial, p, line, one, est
                        break
                    if spent + reserved + est > o.budget_usd:
                        study.tell(trial, state=TrialState.PRUNED)
                        line["skipped"] = f"would pass the generation cap ({spent:.4f} spent, {reserved:.4f} running, of {o.budget_usd})"
                        print(json.dumps(line), flush=True)
                        log.append(line)
                        continue
                    reserved += est
                    pending[pool.submit(run_setup, gen, int(line["trial"][1:]), p, o.samples, one)] = (trial, line, est)
                    continue
                n += 1
                # A setup already run (any generation) or already asked in this one is told as
                # pruned and the sampler asked again, so a generation's setups are all different.
                for _ in range(200):
                    trial = study.ask()
                    p = suggest(trial, models)
                    key = json.dumps(p, sort_keys=True)
                    if key not in seen:
                        break
                    study.tell(trial, state=TrialState.PRUNED)
                else:
                    print(json.dumps(dict(stopped=f"no new setup after 200 asks; {n - 1} setups this generation")), flush=True)
                    n = o.trials
                    break
                seen.add(key)
                trial.set_user_attr("gen", gen)
                trial.set_user_attr("id", f"T{n}")
                one = cost_estimate(p["model"], p["mode"], len(UNITS), costs)
                est = one * o.samples
                line = dict(trial=f"T{n}", params=p, estimate_usd=round(est, 4))
                if o.dry_run:
                    print(json.dumps(line), flush=True)
                    continue
                # A setup that does not fit yet waits for the runs in flight; it is skipped only
                # when nothing is running and it still does not fit.
                if spent + reserved + est > o.budget_usd:
                    held = trial, p, line, one, est
                    continue
                reserved += est
                run_cap = one   # each run stops at its own reservation, so runs in flight never share slack
                pending[pool.submit(run_setup, gen, n, p, o.samples, run_cap)] = (trial, line, est)
            if not pending:
                break
            done, _ = wait(pending, return_when=FIRST_COMPLETED)
            for f in done:
                trial, line, est = pending.pop(f)
                reserved -= est
                runs, err = f.result()
                spent += sum(outcome(i)[4] for i in runs)
                if not runs:
                    study.tell(trial, state=TrialState.FAIL)
                    line["error"] = err
                else:
                    values, failed, length = summarise(runs)
                    trial.set_user_attr("failed_share", failed)
                    study.tell(trial, values)
                    line.update(values=[round(v, 4) for v in values], failed_share=round(failed, 4), length=round(length, 4),
                                cost_usd=round(sum(outcome(i)[4] for i in runs), 5), samples=len(runs))
                print(json.dumps(line), flush=True)
                log.append(line)
        pool.shutdown()
        if o.dry_run:
            return
        front = [dict(gen=t.user_attrs.get("gen", gen), id=t.user_attrs.get("id"), params=t.params, values=t.values)
                 for t in study.best_trials]
        os.makedirs(os.path.join(EV, f"gen{gen}"), exist_ok=True)
        json.dump(dict(generation=gen, spent_usd=round(spent, 5), trials=log, pareto_front=front),
                  open(os.path.join(EV, f"gen{gen}", "search.json"), "w", encoding="utf-8", newline="\n"), indent=2, default=str)
        print(json.dumps(dict(generation=gen, spent_usd=round(spent, 5), front=len(front))), flush=True)


if __name__ == "__main__":
    main()
