"""Run the example inputs with the plain and the instrumented energyplus, check, and split cases.

Usage: python3 evolve/whole/recorder/runs.py [--only NAME] [--no-twice]

For each input in RUNS: a copy of the IDF with weather-file run periods off and sizing periods on
(design days only) is run three times, in .build/rec/runs/<name>/{base,rec,rec2}:
  base  ~/github/EnergyPlus/build-full/Products/energyplus (uninstrumented)
  rec   ~/github/ep-rec/build/Products/energyplus with REC_OUT (recording)
  rec2  the same again (determinism)
All runs under libfaketime (FAKE); the recording runs also with REPRO and setarch -R.
Checks: every eplus* output of rec equals base byte for byte (no masking), and rec.jsonl ==
rec2.jsonl byte for byte. Then .build/rec/cases/<F>.jsonl is rebuilt from the rec runs (inputs in
RUNS order, records in the order the calls finished) and summary.json is written.
"""
import filecmp, glob, json, os, re, shutil, subprocess, sys, time
from collections import defaultdict

HOME = os.path.expanduser("~")
EP = os.path.join(HOME, "github/EnergyPlus")
BASE_BIN = os.path.join(EP, "build-full/Products/energyplus")
REC_BIN = os.path.join(HOME, "github/ep-rec/build/Products/energyplus")
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), ".build/rec")
WEATHER = os.path.join(EP, "weather/USA_IL_Chicago-OHare.Intl.AP.725300_TMY3.epw")
RUNS = ["1ZoneUncontrolled", "1ZoneEvapCooler", "5ZoneAirCooled", "PlantLoopHeatPump_EIR_WaterSource"]

# Every run sees the same frozen wall clock (libfaketime), so outputs and records hold no run date.
FAKE = {"FAKETIME": "2026-01-01 00:00:00", "LD_PRELOAD": "/usr/lib/x86_64-linux-gnu/faketime/libfaketime.so.1"}

# Recording runs also get fresh heap memory zero-filled (glibc fills allocations with
# MALLOC_PERTURB_ ^ 0xff) and no address randomisation (setarch -R): encoders read fields that
# EnergyPlus allocates and never sets, and those must not hold leftovers of earlier allocations.
REPRO = {"MALLOC_PERTURB_": "255"}

# Diagnostics only (outputs must be identical raw): lines that carry the date/time of the run or how long it took.
MASK = [
    re.compile(rb"YMD=\d{4}\.\d{2}\.\d{2} \d{2}:\d{2}"),
    re.compile(rb"Elapsed Time=.*$", re.M),
    re.compile(rb"\b\d{4}-\d{2}-\d{2}\b"),
    re.compile(rb"\b\d{2}:\d{2}:\d{2}\b"),
]


def masked(b):
    for m in MASK:
        b = m.sub(b"<masked>", b)
    return b


def prepare(name):
    src = open(os.path.join(EP, "testfiles", name + ".idf"), encoding="latin-1").read()
    m = re.search(r"SimulationControl\s*,([^;]*);", src, re.I)
    fields = m.group(1).split(",")
    def setf(i, v):
        f = fields[i]
        fields[i] = re.sub(r"^(\s*)\w+", lambda mm: mm.group(1) + v, f, count=1)
    setf(3, "Yes")  # run simulation for sizing periods
    setf(4, "No")   # run simulation for weather file run periods
    src = src[:m.start(1)] + ",".join(fields) + src[m.end(1):]
    d = os.path.join(OUT, "runs", name)
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, name + ".idf")
    open(p, "w", encoding="latin-1").write(src)
    return d, p


def run(binary, d, idf, env=None):
    # Every run writes into the same <input>/out folder (paths end up in outputs and records),
    # which is then renamed to d.
    shutil.rmtree(d, ignore_errors=True)
    out = os.path.join(os.path.dirname(d), "out")
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    cmd = [binary, "-w", WEATHER, "-d", out, idf]
    if env is not None:  # recording: fixed heap contents and addresses (see REPRO)
        env = dict(env, **REPRO)
        cmd = ["setarch", "x86_64", "-R", *cmd]
    env = dict(env or os.environ, **FAKE)
    t0 = time.time()
    import resource
    # a recording that runs away fails alone (16 GB address space) instead of filling the WSL VM
    cap = (lambda: resource.setrlimit(resource.RLIMIT_AS, (16 << 30, 16 << 30))) if "REC_OUT" in env else None
    p = subprocess.run(cmd, capture_output=True, env=env, preexec_fn=cap)
    dt = time.time() - t0
    open(os.path.join(out, "stdout.txt"), "wb").write(p.stdout + p.stderr)
    os.rename(out, d)
    return p.returncode, dt


def compare(a, b):
    diffs = []
    fa = sorted(os.path.basename(x) for x in glob.glob(os.path.join(a, "eplus*")))
    fb = sorted(os.path.basename(x) for x in glob.glob(os.path.join(b, "eplus*")))
    if fa != fb:
        diffs.append(f"file sets differ: {sorted(set(fa) ^ set(fb))}")
    raw_same = 0
    for f in fa:
        if f not in fb:
            continue
        x = open(os.path.join(a, f), "rb").read()
        y = open(os.path.join(b, f), "rb").read()
        if x == y:
            raw_same += 1
        else:
            diffs.append(f + ("" if masked(x) != masked(y) else " (only time lines)"))
    return diffs, len(fa), raw_same


def main():
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else None
    twice = "--no-twice" not in sys.argv
    names = [n for n in RUNS if not only or n == only]
    summary = {"runs": {}}
    for name in names:
        d, idf = prepare(name)
        rc_b, t_b = run(BASE_BIN, os.path.join(d, "base"), idf)
        env = dict(os.environ, REC_OUT=os.path.join(d, "rec.jsonl"), REC_RUN=name)
        rc_r, t_r = run(REC_BIN, os.path.join(d, "rec"), idf, env)
        info = {"rc_base": rc_b, "rc_rec": rc_r, "seconds_base": round(t_b, 2), "seconds_rec": round(t_r, 2)}
        diffs, n, raw_same = compare(os.path.join(d, "base"), os.path.join(d, "rec"))
        info.update(outputs=n, outputs_identical_raw=raw_same, outputs_differ=diffs)
        if twice:
            os.rename(os.path.join(d, "rec.jsonl"), os.path.join(d, "rec1.jsonl"))
            rc2, t2 = run(REC_BIN, os.path.join(d, "rec2"), idf, env)  # same REC_OUT path as the first
            os.rename(os.path.join(d, "rec.jsonl"), os.path.join(d, "rec2.jsonl"))
            os.rename(os.path.join(d, "rec1.jsonl"), os.path.join(d, "rec.jsonl"))
            same = filecmp.cmp(os.path.join(d, "rec.jsonl"), os.path.join(d, "rec2.jsonl"), shallow=False)
            info.update(rc_rec2=rc2, seconds_rec2=round(t2, 2), records_deterministic=same)
            os.remove(os.path.join(d, "rec2.jsonl"))  # only needed for the comparison
        info["record_bytes"] = os.path.getsize(os.path.join(d, "rec.jsonl"))
        summary["runs"][name] = info
        print(name, json.dumps(info), flush=True)
    # split into cases
    cases = os.path.join(OUT, "cases")
    shutil.rmtree(cases, ignore_errors=True)
    os.makedirs(cases)
    # streamed: the recordings are many GB, so lines are appended to per-function files
    per = {}
    handles = {}
    stats = defaultdict(int)

    def out_for(fid):
        h = handles.get(fid)
        if h is None:
            if len(handles) >= 512:
                for k in list(handles)[:256]:
                    handles.pop(k).close()
            h = handles[fid] = open(os.path.join(cases, fid + ".jsonl"), "ab")
        return h

    for name in RUNS:
        p = os.path.join(OUT, "runs", name, "rec.jsonl")
        if not os.path.exists(p):
            continue
        with open(p, "rb") as f:
            for line in f:
                m = re.match(rb'\{"f":"(F\d+)"', line)
                fid = m.group(1).decode()
                per[fid] = True
                out_for(fid).write(line)
                stats["records"] += 1
                if b'"too_big":' in line[:200] and b'"this_before"' not in line:
                    stats["too_big"] += 1
                if b'"rec_error":' in line and b'"this_before"' not in line:
                    stats["rec_error"] += 1
    for h in handles.values():
        h.close()
    stats["functions_with_cases"] = len(per)
    stats["bytes"] = sum(os.path.getsize(p) for p in glob.glob(os.path.join(cases, "*.jsonl")))
    summary["cases"] = dict(stats)
    json.dump(summary, open(os.path.join(OUT, "summary.json"), "w"), indent=1)
    print(json.dumps(summary["cases"]))


if __name__ == "__main__":
    main()
