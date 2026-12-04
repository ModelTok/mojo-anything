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
    MAX_SWARM_USD. Output caps bound the reply, so this overstates a run that stops early."""
    key = (slice_, p["context"], p["contract_style"], p["pack_core"], p["pack_lang"], p.get("cpp_pack"), p["short"], p.get("rename"))
    if dry is None:
        if key not in _DRY:
            cmd = "python3 evolve/swarm/swarm.py 0 dry " + " ".join(swarm_args(p, slice_)) + " --dry-run"
            out = subprocess.run(WSL + [cmd], capture_output=True, text=True, encoding="utf-8", errors="replace")
            _DRY[key] = json.loads(out.stdout.strip().splitlines()[-1])
        dry = _DRY[key]
    pin, pout = price(p["model"])
    one = dry["input_tokens_est"] * pin + dry["output_cap"] * pout
    return min(MAX_SWARM_USD, one * (1 + p["repair"] + (1 if p.get("final_agent") else 0)))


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
            print(json.dumps(dict(swarm_generation=gen, setups=len([1 for _ in range(o.trials)]), estimate_usd=round(total_est, 4),
                                  budget_usd=o.budget_usd)), flush=True)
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


