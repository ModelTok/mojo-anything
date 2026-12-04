"""Score Pareto-front setups on units the Optuna search never saw: search.TEST (split.json).

The first pass (2026-11-27, before split.json) scored gens 9-12's front on all 46 C++ units outside
the six the search then used; its runs stay in evolve/holdout/g<gen>T<n>/. C++ pack v2 was trained on GEPA's train and val units, so a v2 setup
is scored clean on merge_sum, Triple and TimeSpan only. Units go 3 to a call, as the search's C++
group did. Temperature 0 and seed 0, as in the search; one run per chunk.

Run on Windows: uv run --no-project --with optuna python <path>/evolve/holdout.py [--gen N] [--budget-usd 0.15]
--gen N scores gen N's Pareto front (default: the newest gen with a search.json); --front 11:T6,12:T2
names setups instead. Writes evolve/holdout/<out>/<setup>/run.json (one individual per chunk) and
evolve/holdout/<out>/summary.json, <out> being test-gen<N>."""
import argparse, importlib.util, json, os, subprocess, sys, threading
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.argv, argv = sys.argv[:1], sys.argv[1:]
spec = importlib.util.spec_from_file_location("search", os.path.join(HERE, "search.py"))
s = importlib.util.module_from_spec(spec)
spec.loader.exec_module(s)

GEPA_TEST = ["merge_sum", "Triple", "TimeSpan"]
# A chunk of 3 units cost $0.0003-0.0007 in the first pass; each run stops at this, and this much
# is reserved while it runs.
RUN_CAP = 0.005


def setups(front):
    out = []
    for gen, tid in front:
        doc = json.load(open(os.path.join(HERE, f"gen{gen}", "search.json"), encoding="utf-8"))
        t = next(x for x in doc["trials"] if x["trial"] == tid)
        out.append((f"g{gen}{tid}", t["params"], t["values"]))
    return out


def newest_gen():
    import glob, re
    return max(int(re.search(r"gen(\d+)", f).group(1)) for f in glob.glob(os.path.join(HERE, "gen*", "search.json")))


def front_of(gen):
    doc = json.load(open(os.path.join(HERE, f"gen{gen}", "search.json"), encoding="utf-8"))
    return [(x["gen"], x["id"]) for x in doc["pareto_front"]]


def swarm_setups(gen, front=None):
    """A swarm generation's front (or the named setups) as (name, params)."""
    doc = json.load(open(os.path.join(HERE, f"swarm-gen{gen}", "search.json"), encoding="utf-8"))
    ids = front or [(x["gen"], x["id"]) for x in doc["pareto_front"]]
    out = []
    for g, tid in ids:
        d = doc if g == gen else json.load(open(os.path.join(HERE, f"swarm-gen{g}", "search.json"), encoding="utf-8"))
        t = next(x for x in d["trials"] if x["trial"] == tid)
        out.append((f"sg{g}{tid}", t["params"]))
    return out


def swarm_jobs(found):
    """One swarm run per setup, on the held-out slice only."""
    return [(name, p, s.SWARM_TEST) for name, p in found]


def swarm_holdout(o):
    """--swarm: score a swarm generation's front on idf_parser, which the search never saw; writes
    evolve/holdout/swarm-test-gen<N>/<setup>-idf_parser/individual.json and summary.json."""
    gen = o.gen or max(int(os.path.basename(d)[len("swarm-gen"):]) for d in
                       __import__("glob").glob(os.path.join(HERE, "swarm-gen*")) if os.path.exists(os.path.join(d, "search.json")))
    front = [(int(a), b) for a, b in (x.split(":") for x in o.front.split(","))] if o.front else None
    out_dir = f"evolve/holdout/swarm-test-gen{gen}"
    lock, state, summary = threading.Lock(), {"spent": 0.0, "skipped": 0}, []

    def run(job):
        name, p, sl = job
        rid = f"{name}-{sl}"
        f = os.path.join(os.path.dirname(HERE), out_dir.replace("/", os.sep), rid, "individual.json")
        if os.path.exists(f):
            return name, p, json.load(open(f, encoding="utf-8"))
        cap = s.swarm_estimate(p, sl)
        with lock:
            if state["spent"] + cap > o.budget_usd:
                state["skipped"] += 1
                return name, p, None
            state["spent"] += cap
        ind, err = s.swarm_run_one(0, rid, p, sl, cap, run_dir=out_dir)
        with lock:
            state["spent"] += (ind["kpis"]["cost_usd"] if ind else 0.0) - cap
        if ind is None:
            print(json.dumps(dict(setup=name, error=err)), flush=True)
        return name, p, ind

    with ThreadPoolExecutor(max_workers=max(1, o.parallel)) as pool:
        for name, p, ind in pool.map(run, swarm_jobs(swarm_setups(gen, front))):
            row = dict(setup=name, params=p)
            if ind:
                row.update(values=s.swarm_values([ind]), kpis={k: ind["kpis"][k] for k in (
                    "glued_share", "isolated_share", "case_share", "entry", "usd_per_1k_correct", "efficiency", "cost_usd",
                    "failing_after_round", "failures_by_cause")})
            summary.append(row)
            print(json.dumps(row), flush=True)
    os.makedirs(os.path.join(os.path.dirname(HERE), out_dir.replace("/", os.sep)), exist_ok=True)
    json.dump(dict(slice=s.SWARM_TEST, spent_usd=round(state["spent"], 5), skipped=state["skipped"], setups=summary),
              open(os.path.join(os.path.dirname(HERE), out_dir.replace("/", os.sep), "summary.json"), "w", encoding="utf-8",
                   newline="\n"), indent=2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--budget-usd", type=float, default=0.15)
    ap.add_argument("--parallel", type=int, default=10)
    ap.add_argument("--chunk", type=int, default=3)
    ap.add_argument("--gen", type=int, help="score this gen's Pareto front (default: the newest)")
    ap.add_argument("--front", help="setups as gen:id,gen:id instead of a gen's front")
    ap.add_argument("--swarm", action="store_true", help="score a swarm generation's front on idf_parser")
    o = ap.parse_args(argv)
    if o.swarm:
        return swarm_holdout(o)
    gen = o.gen or newest_gen()
    front = [(int(a), b) for a, b in (x.split(":") for x in o.front.split(","))] if o.front else front_of(gen)
    out_dir = f"test-gen{gen}"
    units = list(s.TEST)
    chunks = [units[i:i + o.chunk] for i in range(0, len(units), o.chunk)]
    found = setups(front)
    jobs = [(name, p, k, c) for name, p, _ in found for k, c in enumerate(chunks)]
    lock, state = threading.Lock(), {"spent": 0.0, "skipped": 0}

    def run(job):
        name, p, k, c = job
        rid = f"c{k:02d}"
        f = os.path.join(HERE, "holdout", out_dir, name, rid, "individual.json")
        if os.path.exists(f):   # done in an earlier pass: reuse, no call
            return name, c, json.load(open(f, encoding="utf-8"))
        with lock:
            if state["spent"] + RUN_CAP > o.budget_usd:
                state["skipped"] += 1
                return None
            state["spent"] += RUN_CAP   # reserve; corrected below
        args = s.api_args(p)
        args[args.index("--units") + 1] = ",".join(c)
        cmd = "python3 evolve/api_run.py " + " ".join(["0", rid] + args + ["--budget-usd", str(RUN_CAP), "--run-dir", f"evolve/holdout/{out_dir}/{name}"])
        out = subprocess.run(s.WSL + [cmd], capture_output=True, text=True, encoding="utf-8", errors="replace")
        ind = json.load(open(f, encoding="utf-8")) if os.path.exists(f) else None
        with lock:
            state["spent"] += (s.outcome(ind)[4] if ind else 0.0) - RUN_CAP
        if ind is None:
            print(json.dumps(dict(setup=name, chunk=rid, error=(out.stdout + out.stderr)[-300:])), flush=True)
        return name, c, ind

    # The first pass ran budget / 0.02 at once and still skipped 41 of 80 chunks with $0.016 spent:
    # spend so far plus six reservations passed the cap. Reservations are now RUN_CAP each.
    with ThreadPoolExecutor(max_workers=max(1, o.parallel)) as pool:
        done = [r for r in pool.map(run, jobs) if r]
    summary = []
    for name, p, values in found:
        rows = [(c, i) for n, c, i in done if n == name and i]
        per_unit = {u: r for _, i in rows for u, r in i["results"].items()}
        def score(names):
            got = [per_unit[u] for u in names if u in per_unit]
            passed = sum(r.get("passed") or 0 for r in got)
            total = sum(r.get("total") or 0 for r in got)
            return dict(units=len(got), units_all_pass=sum(1 for r in got if r.get("total") and r.get("passed") == r.get("total")),
                        cases_passed=passed, cases=total)
        src = sum(i["kpis"]["source_tokens"] for _, i in rows)
        tok = sum(i["kpis"]["agent_tokens"] for _, i in rows)
        cost = sum(s.outcome(i)[4] for _, i in rows)
        v2 = p.get("cpp_pack") == "v2" and p.get("pack_lang")
        summary.append(dict(setup=name, params=p, search=dict(efficiency=round(values[0], 2), usd_per_1k=round(values[1], 5)),
                            holdout=dict(all=score(units), clean=score(GEPA_TEST if v2 else units),
                                         efficiency=round(100 * src / tok, 2) if tok else None,
                                         usd_per_1k=round(1000 * cost / src, 5) if src else None, cost_usd=round(cost, 5),
                                         chunks_run=len(rows), of=len(chunks)),
                            clean_set="GEPA test units only (pack v2 trained on the rest)" if v2 else "all held-out units"))
        print(json.dumps(summary[-1]), flush=True)
    json.dump(dict(units=units, spent_usd=round(state["spent"], 5), skipped_chunks=state["skipped"], setups=summary),
              open(os.path.join(HERE, "holdout", out_dir, "summary.json"), "w", encoding="utf-8", newline="\n"), indent=2)
    print(json.dumps(dict(spent_usd=round(state["spent"], 5), skipped_chunks=state["skipped"])), flush=True)


if __name__ == "__main__":
    main()
