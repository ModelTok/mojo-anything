"""GEPA on knowledge/from-cpp.md, as an experiment of its own.

The candidate is the pack's text. A task model (Haiku 5.5, no thinking, core pack + the candidate,
no repair rounds) ports a batch of C++ units; each unit scores the share of its cases that pass.
A reflection model reads the failures (build errors, wrong cases) and rewrites the pack.

Units: train and val come from the transpilers frozen set (units.json "pool": "gepa"); the test set
is the six C++ units the Optuna runs and gens 6-7 use, which GEPA never sees. The result compares
the seed pack and GEPA's best on the test set, two samples each.

Run on Windows (GEPA from uv's cache; ports and builds go through WSL):
  uv run --no-project --with gepa python \\\\wsl.localhost\\Ubuntu-24.04\\home\\bart\\github\\mojo-anything\\evolve\\gepa_cpp.py --dry-run
"""
import argparse, hashlib, json, os, statistics, subprocess, sys, time

import gepa
from gepa.core.adapter import EvaluationBatch

EV = os.path.dirname(os.path.abspath(__file__))
OUT_REL = "evolve/gepa/run2"   # --run-name sets it; run 1's files sit in evolve/gepa/ itself
OUT = os.path.join(EV, "gepa", "run2")
WSL = ["wsl", "-d", "Ubuntu-24.04", "--", "/home/bart/bin/ma"]
# Only models that accept temperature, at temperature 0 and seed 0 (the owner's rule, 2026-11-26).
# Runs 1 and 2 used Haiku 5.5 (task) and Sonnet 5.5 (reflection), which accept neither.
TASK_MODEL = "deepseek/deepseek-v4.1-flash"
REFLECTOR = "deepseek/deepseek-v4-pro-0813"


def supports_temperature(model):
    data = json.load(open(os.path.join(EV, "openrouter_models.json"), encoding="utf-8"))
    return any(d["id"] == model and "temperature" in d.get("supported_parameters", []) for d in data.get("data", data))
TEST = ["levenshtein", "Triangle", "parse_positive", "merge_sum", "Triple", "TimeSpan"]
SPENT = {"task": 0.0, "reflect": 0.0}
UNITS = json.load(open(os.path.join(EV, "units.json"), encoding="utf-8"))


def log(**kw):
    kw["t"] = time.strftime("%H:%M:%S")
    kw["spent"] = round(SPENT["task"] + SPENT["reflect"], 5)
    open(os.path.join(OUT, "log.jsonl"), "a", encoding="utf-8").write(json.dumps(kw) + "\n")
    print(json.dumps({k: v for k, v in kw.items() if k != "text"}), flush=True)


def wsl(cmd, stdin=None):
    return subprocess.run(WSL + [cmd], input=stdin, capture_output=True, text=True, encoding="utf-8", errors="replace")


def pack_file(text):
    sha = hashlib.sha256(text.encode()).hexdigest()[:12]
    os.makedirs(os.path.join(OUT, "packs"), exist_ok=True)
    path = os.path.join(OUT, "packs", f"{sha}.md")
    if not os.path.exists(path):
        open(path, "w", encoding="utf-8", newline="\n").write(text)
    return f"{OUT_REL}/packs/{sha}.md", sha


_facts = {}


def fact_check(text):
    """(ok, error): every Mojo example in the pack must build with each function referenced
    (check_pack.py). Cached per pack."""
    rel, sha = pack_file(text)
    if sha not in _facts:
        out = wsl(f"python3 evolve/check_pack.py {rel}")
        try:
            r = json.loads(out.stdout.strip().splitlines()[-1])
        except (IndexError, json.JSONDecodeError):
            r = {"ok": False, "error": "check_pack.py failed: " + (out.stderr or out.stdout)[-300:]}
        _facts[sha] = (r["ok"], r.get("error", ""), r.get("code", ""))
        log(event="fact_check", pack=sha, ok=r["ok"], examples=r.get("examples"), error=r.get("error", "")[:300])
    return _facts[sha]


_n = [0]


def port(text, names, tag):
    """Port `names` with this pack; returns {unit: (result, code)}."""
    rel, sha = pack_file(text)
    _n[0] += 1
    rid = f"{tag}{_n[0]:04d}-{sha[:8]}"
    cmd = (f"python3 evolve/api_run.py 0 {rid} --run-dir {OUT_REL}/runs --model {TASK_MODEL} --effort none "
           f"--units {','.join(names)} --mode batch --repair 0 --max-tokens 8000 --pack-core "
           f"--pack-lang --pack-lang-file cpp={rel} --budget-usd 0.05 --temperature 0 --seed 0")
    out = wsl(cmd)
    try:
        json.loads(out.stdout.strip().splitlines()[-1])
    except (IndexError, json.JSONDecodeError):
        log(event="port_failed", id=rid, error=(out.stdout + out.stderr)[-400:])
        return {n: ({"compiles": False, "build_error": "the run failed: " + (out.stderr or out.stdout)[-300:]}, "") for n in names}
    doc = json.load(open(os.path.join(OUT, "runs", "run.json"), encoding="utf-8"))
    ind = next(i for i in doc["individuals"] if i["id"] == rid)
    cost = ind["kpis"]["usage"]["cost_usd"] or 0.0
    SPENT["task"] += cost
    got = {}
    for n in names:
        p = os.path.join(OUT, "runs", rid, f"{n}.mojo")
        got[n] = (ind["results"][n], open(p, encoding="utf-8").read() if os.path.exists(p) else "")
    log(event="port", id=rid, pack=sha, units=names, cost=cost, tokens=ind["kpis"]["agent_tokens"],
        scores={n: score(r) for n, (r, _) in got.items()})
    return got


def score(r):
    return (r.get("passed") or 0) / r["total"] if r.get("compiles") and r.get("total") else 0.0


def source(n):
    return open(os.path.join(EV, "..", UNITS[n]["source"]), encoding="utf-8").read().strip()


def driver(n):
    return open(os.path.join(EV, "cpp_units", n, "driver.cpp"), encoding="utf-8").read().strip()[:1500]


def feedback(r):
    if score(r) == 1.0:
        return "All cases pass."
    if not r.get("compiles"):
        return "The Mojo did not build:\n" + (r.get("build_error") or "")[:1200]
    parts = [f"{r.get('passed')}/{r.get('total')} cases pass."]
    if r.get("run_error"):
        parts.append("Crash: " + r["run_error"][:400])
    if r.get("fails"):
        parts.append("Failing cases (line, want, got): " + json.dumps(r["fails"][:6], ensure_ascii=False)[:900])
    return "\n".join(parts)


class Adapter:
    """Scores each unit by its share of passing cases. A pack more than twice the seed's length is
    scaled down in proportion: GEPA's prompts tend to grow, and the pack is sent on every call."""
    propose_new_texts = None

    def __init__(self, seed_len):
        self.seed_len = seed_len

    def evaluate(self, batch, candidate, capture_traces=False):
        text = candidate["from_cpp"]
        ok, err, code = fact_check(text)
        if not ok:
            # A pack whose own Mojo example does not build teaches something false: score 0 and
            # tell the reflection model which example failed, without spending a port on it.
            bad = {"compiles": False, "build_error": "THE PACK ITSELF IS WRONG: its Mojo example does not build "
                   f"with Mojo 1.2, so no unit was ported.\n{err}\nThe example:\n{code}"}
            traj = [dict(unit=n, result=bad, code="") for n in batch]
            return EvaluationBatch(outputs=["" for _ in batch], scores=[0.0 for _ in batch],
                                   trajectories=traj if capture_traces else None)
        got = port(text, list(batch), "e")
        size = min(1.0, 2 * self.seed_len / max(len(text), 1))
        scores = [score(got[n][0]) * size for n in batch]
        traj = [dict(unit=n, result=got[n][0], code=got[n][1]) for n in batch]
        return EvaluationBatch(outputs=[got[n][1] for n in batch], scores=scores, trajectories=traj if capture_traces else None)

    def make_reflective_dataset(self, candidate, eval_batch, components_to_update):
        # The C++ driver shows which call printed each expected line, so a wrong value can be traced
        # to the C++ semantics behind it (a map's operator[] inserting, / truncating toward zero).
        recs = [{"Inputs": f"C++ unit `{t['unit']}`:\n{source(t['unit'])}\n\nMojo interface asked for:\n{UNITS[t['unit']]['exports']}"
                           f"\n\nC++ driver; each printed line is one case, numbered from 1:\n{driver(t['unit'])}",
                 "Generated Outputs": t["code"][:3000], "Feedback": feedback(t["result"])}
                for t in eval_batch.trajectories]
        return {c: recs for c in components_to_update}


def reflection_lm(model, effort, cap):
    def lm(prompt):
        if SPENT["task"] + SPENT["reflect"] >= cap:
            raise RuntimeError("budget reached")
        out = wsl(f"python3 evolve/gepa_reflect.py {model} {effort}", stdin=prompt)
        try:
            r = json.loads(out.stdout.strip().splitlines()[-1])
        except (IndexError, json.JSONDecodeError):
            raise RuntimeError("reflection failed: " + (out.stdout + out.stderr)[-400:])
        SPENT["reflect"] += r["usage"].get("cost_usd") or 0.0
        log(event="reflect", model=model, cost=r["usage"].get("cost_usd"), tokens=r["usage"]["prompt"] + r["usage"]["completion"], text=r["text"])
        return r["text"]
    return lm


class Budget:
    def __init__(self, cap):
        self.cap = cap

    def __call__(self, state):
        return SPENT["task"] + SPENT["reflect"] >= self.cap


# Run 2's val: the four hard units (maps that insert defaults, negative division, generics with
# trait bounds) and the five frozen units run 1's seed did not find trivial. Run 1's val was so easy
# that one unit picked the winner.
VAL_FROZEN = ["clamp_functor", "lookup_default", "Matrix2", "Box3", "collatz_steps_capped"]


def split():
    frozen = [n for n, u in UNITS.items() if u.get("pool") == "gepa"]
    hard_train = [n for n, u in UNITS.items() if u.get("pool") == "gepa-train"]
    hard_val = [n for n, u in UNITS.items() if u.get("pool") == "gepa-val"]
    val = hard_val + VAL_FROZEN
    return [n for n in frozen if n not in VAL_FROZEN] + hard_train, val


def winner(result):
    """The best val candidate that scores no lower than the seed on any val unit; the seed when
    none does. Run 1's winner raised the mean by fixing one unit and broke a held-out one."""
    seed = result.val_subscores[0]
    ok = [i for i, sub in enumerate(result.val_subscores) if all(sub.get(k, 0.0) >= v for k, v in seed.items())]
    return max(ok, key=lambda i: result.val_aggregate_scores[i])


def test(text, samples):
    rows = []
    for _ in range(samples):
        got = port(text, TEST, "t")
        rows.append({n: score(r) for n, (r, _) in got.items()})
    mean = statistics.mean(statistics.mean(r.values()) for r in rows)
    units_all_pass = statistics.mean(sum(v == 1.0 for v in r.values()) for r in rows)
    return dict(mean_case_share=round(mean, 4), units_all_pass=units_all_pass, of=len(TEST), samples=rows)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--budget-usd", type=float, default=0.30, help="cap on task and reflection spend together")
    ap.add_argument("--metric-calls", type=int, default=150, help="GEPA's max_metric_calls (unit evaluations)")
    ap.add_argument("--reflector", default=REFLECTOR)
    ap.add_argument("--reflector-effort", default="none")
    ap.add_argument("--test-samples", type=int, default=1, help="1: temperature 0 makes a run repeatable")
    ap.add_argument("--run-name", default="run3", help="folder under evolve/gepa/ for this run's files")
    ap.add_argument("--dry-run", action="store_true")
    o = ap.parse_args()
    global OUT, OUT_REL
    OUT_REL, OUT = f"evolve/gepa/{o.run_name}", os.path.join(EV, "gepa", o.run_name)
    for m in (TASK_MODEL, o.reflector):
        if not supports_temperature(m):
            sys.exit(f"{m} does not accept temperature (OpenRouter metadata); only such models run")
    train, val = split()
    seed = open(os.path.join(EV, "knowledge", "from-cpp.md"), encoding="utf-8").read()
    print(json.dumps(dict(train=train, val=val, test=TEST, seed_chars=len(seed), budget=o.budget_usd,
                          reflector=o.reflector, metric_calls=o.metric_calls)), flush=True)
    if o.dry_run:
        return
    os.makedirs(OUT, exist_ok=True)
    result = gepa.optimize(
        seed_candidate={"from_cpp": seed}, trainset=train, valset=val, adapter=Adapter(len(seed)),
        use_merge=True, max_merge_invocations=3,   # system-aware merge of front candidates (README)
        reflection_lm=reflection_lm(o.reflector, o.reflector_effort, o.budget_usd),
        reflection_minibatch_size=3, max_metric_calls=o.metric_calls, stop_callbacks=[Budget(o.budget_usd * 0.8)],
        run_dir=os.path.join(OUT, "state"), cache_evaluation=True, seed=0, raise_on_exception=False)
    w = winner(result)
    best = result.candidates[w]["from_cpp"]
    val_scores = list(result.val_aggregate_scores)
    log(event="gepa_done", candidates=len(result.candidates), val_seed=val_scores[0], val_top=max(val_scores),
        winner=w, val_winner=val_scores[w])
    open(os.path.join(OUT, "winner.md"), "w", encoding="utf-8", newline="\n").write(best)
    t_seed = test(seed, o.test_samples)
    t_best = test(best, o.test_samples) if w != 0 else t_seed
    # Into the Optuna search only when it does not lose on the held-out test.
    promoted = w != 0 and t_best["mean_case_share"] >= t_seed["mean_case_share"]
    if promoted:
        open(os.path.join(EV, "knowledge", "from-cpp.v2.md"), "w", encoding="utf-8", newline="\n").write(best)
    report = dict(val_seed=val_scores[0], val_top=max(val_scores), winner=w, val_winner=val_scores[w],
                  val_subscores=[dict(s) for s in result.val_subscores], candidates=len(result.candidates),
                  seed_chars=len(seed), winner_chars=len(best), test_seed=t_seed, test_winner=t_best,
                  promoted_to_knowledge=promoted,
                  spent=dict(task=round(SPENT["task"], 5), reflect=round(SPENT["reflect"], 5)))
    json.dump(report, open(os.path.join(OUT, "result.json"), "w", encoding="utf-8", newline="\n"), indent=2)
    print(json.dumps(report), flush=True)


if __name__ == "__main__":
    main()
