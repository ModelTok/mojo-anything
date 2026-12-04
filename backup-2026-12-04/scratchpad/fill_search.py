"""Optuna search over the local fill setups (evolve/whole): multi-objective TPE, no API, no spend.

A setup is a served model plus how fill.py prompts and repairs with it. Each one is run on the same held-out
functions with recorded cases and scored on
  maximise  correct:  share whose stored cases all replay bit for bit (a body must compile to be replayed)
  maximise  real:     share that compile with a body that does something where the C++ does something
  minimise  seconds:  generation time per function, all rounds
Temperature 0 and seed 0 throughout, and no drafter: it changes replies between runs.
Functions: whole/.build/sft/heldout_ids.json, whose files no training row comes from. Its files are split
in two of about equal size: one half is searched (dev), the other (test) is scored once with --test on the front.
The study is rebuilt from evolve/fill-gen*/T*/individual.json each time; nothing else holds state.

Runs on Windows, where the GPU is; files cross to WSL through `wsl ... tar`, as WSL cannot reach the server:
  uv run --no-project --with optuna python fill_search.py --models models.json [--trials 6] [--dry-run] [--limit N]
models.json: {"name": {"gguf": "C:/...gguf"}, ...}. One server at a time, on 127.0.0.1:8081; nothing else may use it.
"""
import argparse, collections, concurrent.futures, glob, io, json, os, re, shutil, subprocess, sys, tarfile, threading, time, urllib.request

import optuna
from optuna.distributions import CategoricalDistribution

PORT, SLOTS = 8081, 4
WSL_ROOT = "/home/bart/github/mojo-anything"
OLLAMA = os.path.join(os.environ["LOCALAPPDATA"], "Programs", "Ollama", "lib", "ollama")
HERE = os.path.dirname(os.path.abspath(__file__))
SCRATCH = os.path.join(os.environ.get("LOCALAPPDATA", HERE), "fill-search")
CHUNK = 50
CTX, REPAIR, IDIOMS = ["trim", "full"], [0, 1, 2], ["current", "none", "picked"]
ERRORS, KEEP_BEST = [1, 12], [False, True]
# --each: one change at a time from BASE, on the functions whose stored body replays (regress.py's set)
BASE = {"ctx": "trim", "repair": 0, "idioms": "current", "errors": 12, "keep_best": False, "raw": False}
EACH = {"base": {}, "gate off": {"raw": True}, "idioms picked": {"idioms": "picked"}, "idioms none": {"idioms": "none"},
        "ctx full": {"ctx": "full"}, "repair 2": {"repair": 2}, "repair 2, first error": {"repair": 2, "errors": 1},
        "repair 2, keep best": {"repair": 2, "keep_best": True}, "repair 4, first error": {"repair": 4, "errors": 1}}
LOCK = threading.Lock()  # one generation at a time: the server's slots and the timings are shared


def wsl(cmd, data=None, text=True):
    """A command in the clone; `data` (bytes) goes to its stdin."""
    r = subprocess.run(["wsl", "-d", "Ubuntu-24.04", "--exec", "bash", "-c", f"cd {WSL_ROOT} && {cmd}"], input=data, capture_output=True)
    if r.returncode:
        raise RuntimeError(f"{cmd[:120]}: rc {r.returncode}: {(r.stdout + r.stderr)[-800:].decode(errors='replace')}")
    return r.stdout.decode("utf-8", "replace") if text else r.stdout


def get_dir(remote, local):
    """Copies a WSL folder's files to a new local folder."""
    with tarfile.open(fileobj=io.BytesIO(wsl(f"tar cf - -C {remote} .", text=False))) as t:
        t.extractall(local, filter="data")


def put_dir(local, remote):
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w") as t:
        t.add(local, arcname=".")
    wsl(f"mkdir -p {remote} && tar xf - -C {remote}", data=buf.getvalue())


class Server:
    def __init__(self, gguf):
        env = dict(os.environ, GGML_BACKEND_PATH=os.path.join(OLLAMA, "cuda_v13", "ggml-cuda.dll"))
        env["PATH"] = os.path.join(OLLAMA, "cuda_v13") + ";" + OLLAMA + ";" + env["PATH"]
        os.makedirs(SCRATCH, exist_ok=True)
        self.log = open(os.path.join(SCRATCH, "server.log"), "w")
        self.p = subprocess.Popen([os.path.join(OLLAMA, "llama-server.exe"), "-m", gguf, "--host", "127.0.0.1", "--port", str(PORT),
                                   "-ngl", "99", "-np", str(SLOTS), "-c", str(16384 * SLOTS), "-fa", "on", "--jinja",
                                   "--reasoning-format", "none", "--no-webui"], env=env, stdout=self.log, stderr=subprocess.STDOUT)
        for _ in range(180):
            if self.p.poll() is not None:
                raise RuntimeError("the server stopped while loading; see server.log")
            try:
                if b"ok" in urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2).read():
                    return
            except OSError:
                time.sleep(1)
        self.close()
        raise RuntimeError("the server did not come up")

    def close(self):
        self.p.kill()
        self.p.wait()
        self.log.close()


def port_busy():
    try:
        urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2)
        return True
    except OSError:
        return False


def setup_args(p):
    return (f"--ctx {p['ctx']} --idioms {p['idioms']} --errors-shown {p.get('errors', 12)}" + " --keep-best" * p.get("keep_best", False) +
            " --raw" * p.get("raw", False))


def generate(prompts, out, gguf, rnd):
    r = subprocess.run([sys.executable, os.path.join(HERE, "whole", "local_gen.py"), prompts, out, os.path.basename(gguf), "--round", str(rnd)],
                       capture_output=True, text=True)
    if r.returncode:
        raise RuntimeError("local_gen: " + (r.stdout + r.stderr)[-500:])
    with open(os.path.join(out, "local_gen.json"), encoding="utf-8") as fh:
        doc = json.load(fh)
    errors = sum("error" in c for c in doc["calls"])
    if errors:
        raise RuntimeError(f"{errors} of {len(doc['calls'])} calls failed")
    return doc["seconds"]


def run_setup(tag, p, ids, models, srv=None, shared=None):
    """One setup on `ids`: generation and checking, round by round. Returns its result (individual.json's content).
    `srv`: a server already up, left running. `shared`: {prompt settings: reply folder}, so setups with the same
    first-round prompts start from the same replies and only their own change differs."""
    gguf, base, idl = models[p["model"]]["gguf"], f"evolve/whole/.build/fill/{tag}", ",".join(ids)
    local = os.path.join(SCRATCH, tag)
    shutil.rmtree(local, ignore_errors=True)
    os.makedirs(local)
    run = lambda a: wsl(f"bash evolve/whole/run.sh 'python3 evolve/whole/fill.py --ids {idl} --no-store {setup_args(p)} {a}'")
    wsl(f"rm -rf {base}-p {base}-c {base}-r")  # what an interrupted run of this setup left
    run(f"--prompts-only --repair 0 --run {tag}-p")
    get_dir(base + "-p", os.path.join(local, "p0"))
    replies, secs = os.path.join(local, "replies"), 0.0
    own = None
    if srv is None:
        srv = own = Server(gguf)
    try:
        for rnd in range(1 + p["repair"]):
            prompts = os.path.join(local, f"p{rnd}")
            if rnd:  # the failing functions of the last check, with their errors
                last = os.path.join(local, f"check{rnd - 1}")
                get_dir(base + "-c", last)
                os.makedirs(prompts)
                shutil.copy(os.path.join(local, "p0", "system.txt"), prompts)
                for g in glob.glob(os.path.join(last, f"prompt-r{rnd}-*.txt")):
                    shutil.copy(g, prompts)
            if glob.glob(os.path.join(prompts, f"prompt-r{rnd}-*.txt")):
                with LOCK:
                    key = (p["model"], p["ctx"], p["idioms"], p.get("raw", False))
                    if rnd == 0 and shared is not None and key in shared:
                        shutil.copytree(shared[key][0], replies)
                        secs += shared[key][1]
                    else:
                        took = generate(prompts, replies, gguf, rnd)
                        secs += took
                        if rnd == 0 and shared is not None:
                            shutil.copytree(replies, os.path.join(local, "replies-r0"))
                            shared[key] = (os.path.join(local, "replies-r0"), took)
                put_dir(replies, f"{base}-r")
            run(f"--repair {rnd} --replies {base}-r --run {tag}-c" + " --next-prompts" * (rnd < p["repair"]))
    finally:
        if own:
            own.close()
    res = json.loads(wsl(f"cat {base}-c/result.json"))
    ok, rp = res["compiled"], {}
    if ok:
        wsl(f"python3 evolve/whole/run_bodies.py {base}-c/result.json {base}-c/bodies.json")
        for i in range(0, len(ok), CHUNK):  # the driver's build grows with the functions in it
            wsl(f"bash evolve/whole/run.sh 'python3 evolve/whole/replay.py --ids {','.join(ok[i:i + CHUNK])} --cases-per-fn 8 "
                f"--bodies {base}-c/bodies.json --out {base}-c/replay{i}'")
            rp.update(json.loads(wsl(f"cat {base}-c/replay{i}/result.json"))["functions"])
    values, stat = score(ids, ok, rp, secs)
    return {"rounds": [r["compiled"] for r in res["rounds"]], "id": tag, "params": p, "functions": len(ids), "status": stat, "seconds": secs,
            "autofixed": len(res.get("autofixed", {})), "templated": len(res.get("templated", [])), "values": values}


def split(count):
    """The held-out files that are searched; the others are for --test. By file, so no near-copies cross over:
    largest file first (count: file -> functions with cases), each to the side with fewer functions so far."""
    dev, sizes = set(), [0, 0]
    for f in sorted(count, key=lambda f: (-count[f], f)):
        side = sizes[0] > sizes[1]
        sizes[side] += count[f]
        if not side:
            dev.add(f)
    return dev


def score(ids, compiled, replayed, seconds):
    """(values, status per function): a body counts as correct only when every one of its recorded cases replays."""
    stat = {k: replayed.get(k, {}).get("status", "not compiled") if k in compiled else "not compiled" for k in ids}
    return [sum(v == "pass" for v in stat.values()) / len(ids), len(compiled) / len(ids), seconds / len(ids)], stat


def functions(limit, test):
    doc = json.loads(wsl("cat evolve/whole/.build/sft/heldout_ids.json"))
    idx = json.loads(wsl("python3 -c \"import json;d=json.load(open('evolve/whole/.build/skeleton_index.json'))['functions'];"
                         "h=json.load(open('evolve/whole/.build/sft/heldout_ids.json'))['with_recorded_cases'];"
                         "print(json.dumps({k:d[k]['file'] for k in h}))\""))
    dev = split(collections.Counter(idx.values()))
    ids = [k for k in doc["with_recorded_cases"] if (idx[k] in dev) != test]
    return ids[:limit] if limit else ids


def history(models):
    """Recorded dev runs in the search space: (params, values) per individual."""
    out = []
    for f in wsl("ls -1 evolve/fill-gen*/T*/individual.json 2>/dev/null || true").split():
        ind = json.loads(wsl(f"cat {f}"))
        if ind["params"]["model"] in models and ind.get("set") == "dev" and set(ind["params"]) == set(dist(models)):
            out.append(ind)
    return out


def dist(models):
    return {"model": CategoricalDistribution(models), "ctx": CategoricalDistribution(CTX), "repair": CategoricalDistribution(REPAIR),
            "idioms": CategoricalDistribution(IDIOMS), "errors": CategoricalDistribution(ERRORS),
            "keep_best": CategoricalDistribution(KEEP_BEST)}


def each(models, name, ids):
    """Every EACH change alone, on `ids`, with one model; prints a row per setup and writes evolve/fill-points/<model>.json."""
    out, shared, srv = {}, {}, Server(models[name]["gguf"])
    def one(item):
        label, change = item
        tag = "pt-" + name + "-" + re.sub(r"\W+", "-", label)
        return label, run_setup(tag, dict(BASE, model=name, **change), ids, models, srv, shared)
    try:
        with concurrent.futures.ThreadPoolExecutor(3) as ex:
            futures = {ex.submit(one, it): it[0] for it in EACH.items()}
            for fu in concurrent.futures.as_completed(futures):
                try:
                    label, res = fu.result()
                except RuntimeError as e:
                    print(json.dumps({"setup": futures[fu], "error": str(e)[:500]}), flush=True)
                    continue
                out[label] = res
                n = collections.Counter(res["status"].values())
                print(json.dumps({"setup": label, "of": len(ids), "correct": n["pass"], "compile": res["rounds"][-1], "rounds": res["rounds"],
                                  "status": n, "gpu_s": round(res["seconds"])}), flush=True)
                wsl("mkdir -p evolve/fill-points && cat > evolve/fill-points/" + name + ".json", data=json.dumps(out, indent=1).encode())
    finally:
        srv.close()


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--models", required=True)
    ap.add_argument("--trials", type=int, default=6)
    ap.add_argument("--limit", type=int, default=0, help="only the first N functions (a smoke run; recorded as set 'smoke')")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--each", metavar="MODEL", help="measure each EACH change alone with this model, on regress.py's functions")
    ap.add_argument("--test", metavar="SETUP", help="score this recorded setup (gen/T) once on the test functions")
    o = ap.parse_args()
    with open(o.models, encoding="utf-8") as fh:
        models = json.load(fh)
    for n, m in models.items():
        if not os.path.exists(m["gguf"]):
            sys.exit(f"{n}: no file {m['gguf']}")
    if o.each:
        ids = json.loads(wsl("cat evolve/whole/.build/regress.json"))["ids"]
        ids = ids[:o.limit] if o.limit else ids
        print(f"{len(ids)} functions whose stored body replays", flush=True)
        if port_busy():
            sys.exit(f"something already answers on 127.0.0.1:{PORT}; stop it first (this script starts its own server)")
        return each(models, o.each, ids)
    ids = functions(o.limit, bool(o.test))
    print(f"{len(ids)} {'test' if o.test else 'dev'} functions with recorded cases", flush=True)
    if not o.dry_run and port_busy():
        sys.exit(f"something already answers on 127.0.0.1:{PORT}; stop it first (this script starts its own server)")
    if o.test:
        ind = json.loads(wsl(f"cat evolve/fill-gen{o.test}/individual.json"))
        res = run_setup("test-" + o.test.replace("/", "-"), ind["params"], ids, models)
        print(json.dumps({k: v for k, v in res.items() if k != "status"}))
        return
    optuna.logging.set_verbosity(optuna.logging.WARNING)
    old = history(list(models))
    gens = [int(x) for x in re.findall(r"fill-gen(\d+)", wsl("ls -d evolve/fill-gen* 2>/dev/null || true"))]
    gen = max(gens, default=0) + 1
    study = optuna.create_study(directions=["maximize", "maximize", "minimize"],
                                sampler=optuna.samplers.TPESampler(seed=gen, multivariate=True, n_startup_trials=4, constant_liar=True))
    for ind in old:
        study.add_trial(optuna.trial.create_trial(params=ind["params"], distributions=dist(list(models)), values=ind["values"]))
    seen = {json.dumps(i["params"], sort_keys=True) for i in old}
    print(f"fill gen {gen}: {len(old)} recorded setups; seed {gen}", flush=True)
    for n in range(1, o.trials + 1):
        for _ in range(200):
            trial = study.ask()
            p = {"model": trial.suggest_categorical("model", list(models)), "ctx": trial.suggest_categorical("ctx", CTX),
                 "repair": trial.suggest_categorical("repair", REPAIR), "idioms": trial.suggest_categorical("idioms", IDIOMS),
                 "errors": trial.suggest_categorical("errors", ERRORS), "keep_best": trial.suggest_categorical("keep_best", KEEP_BEST)}
            if json.dumps(p, sort_keys=True) not in seen:
                break
            study.tell(trial, state=optuna.trial.TrialState.PRUNED)
        else:
            print("no new setup left")
            break
        seen.add(json.dumps(p, sort_keys=True))
        if o.dry_run:
            print(json.dumps({"trial": f"T{n}", "params": p}))
            continue
        try:
            res = run_setup(f"fill-gen{gen}-T{n}", p, ids, models)
        except RuntimeError as e:
            study.tell(trial, state=optuna.trial.TrialState.FAIL)
            print(json.dumps({"trial": f"T{n}", "params": p, "error": str(e)[:600]}), flush=True)
            continue
        study.tell(trial, res["values"])
        res["set"] = "smoke" if o.limit else "dev"
        wsl(f"mkdir -p evolve/fill-gen{gen}/T{n} && cat > evolve/fill-gen{gen}/T{n}/individual.json", data=json.dumps(res, indent=1).encode())
        print(json.dumps({k: v for k, v in res.items() if k != "status"}), flush=True)
    if not o.dry_run:
        front = [{"params": t.params, "values": t.values} for t in study.best_trials]
        wsl(f"mkdir -p evolve/fill-gen{gen} && cat > evolve/fill-gen{gen}/search.json", data=json.dumps({"generation": gen, "front": front}, indent=1).encode())
        print(json.dumps({"generation": gen, "front": front}))


if __name__ == "__main__":
    main()
