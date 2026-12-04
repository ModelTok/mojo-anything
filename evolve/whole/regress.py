"""Regression check for the fill harness: no API, no model. Run it before keeping a change to fill.py, its rules,
idioms.md, autofix.py or replay.py.

    python3 evolve/whole/regress.py make                       the functions: those whose stored body replays
    python3 evolve/whole/regress.py check <replies dir> [--accept] [--run NAME] [fill.py options]
                                                               fill.py on saved replies, replay, compare with the baseline

`make` reads every replay result of the store (.build/replay, .build/replay-store/*), keeps the functions that pass
with a non-empty C++ body, and writes .build/regress.json. `check` compares with .build/regress-base-<replies dir>.json: a function that
was correct and is no longer is a loss and the exit code is 1; --accept writes the result as the new baseline.
Saved replies make it repeatable: the same replies through the same harness give the same score.
"""
import glob, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, ".build")
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
CHUNK = 50


def compare(base, new):
    """(correct before and not now, correct now and not before)."""
    was, now = ({k for k, v in d.items() if v == "pass"} for d in (base, new))
    return sorted(was - now, key=lambda k: int(k[1:])), sorted(now - was, key=lambda k: int(k[1:]))


def make():
    sys.path.insert(0, HERE)
    import fill
    F = json.load(open(os.path.join(B, "skeleton_index.json")))["functions"]
    store = json.load(open(os.path.join(B, "bodies.json")))
    ids = set()
    # .build/replay is left out: the store has changed since (build_sft.py checks its bodies one by one)
    for f in glob.glob(os.path.join(B, "replay-store", "*", "result.json")):
        ids |= {k for k, v in json.load(open(f))["functions"].items() if v["status"] == "pass"}
    ids = {k for k in ids if k in store and fill.cpp_body(fill.cpp_text(F[k])) and not fill.template(F[k], fill.cpp_text(F[k]))}
    ids = sorted(ids, key=lambda k: int(k[1:]))
    json.dump({"ids": ids}, open(os.path.join(B, "regress.json"), "w"))
    print(f"{len(ids)} functions from {len({F[k]['file'] for k in ids})} files")


def sh(*cmd):
    r = subprocess.run(["python3", *cmd], cwd=REPO, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"{cmd[0]} failed: {(r.stdout + r.stderr)[-800:]}")
    return r.stdout


def check(argv):
    replies, rest = argv[0], argv[1:]
    accept = "--accept" in rest
    rest = [x for x in rest if x != "--accept"]
    name = "regress"
    if "--run" in rest:
        i = rest.index("--run")
        name = rest[i + 1]
        del rest[i:i + 2]
    ids = json.load(open(os.path.join(B, "regress.json")))["ids"]
    have = [k for k in ids if os.path.exists(os.path.join(replies, f"reply-r0-{k}.txt"))]
    if not have:
        sys.exit("no replies for the functions of regress.json in " + replies)
    run = os.path.join(B, "fill", name)
    print(sh("evolve/whole/fill.py", "--ids", ",".join(have), "--no-store", "--repair", "0", "--replies", replies, "--run", name, *rest).splitlines()[-1])
    ok = json.load(open(os.path.join(run, "result.json")))["compiled"]
    sh("evolve/whole/run_bodies.py", os.path.join(run, "result.json"), os.path.join(run, "bodies.json"))
    status = dict.fromkeys(have, "not compiled")
    for i in range(0, len(ok), CHUNK):
        out = os.path.join(run, f"replay{i}")
        sh("evolve/whole/replay.py", "--ids", ",".join(ok[i:i + CHUNK]), "--cases-per-fn", "8", "--bodies", os.path.join(run, "bodies.json"), "--out", out)
        for k, v in json.load(open(os.path.join(out, "result.json")))["functions"].items():
            status[k] = v["status"]
    path = os.path.join(B, f"regress-base-{os.path.basename(os.path.normpath(replies))}.json")
    print(f"{sum(v == 'pass' for v in status.values())} of {len(have)} correct, {len(ok)} compile")
    lost = []
    if os.path.exists(path):
        lost, gained = compare(json.load(open(path)), status)
        print("lost", lost, "gained", gained)
    else:
        print("no baseline yet; --accept makes this one")
    if accept:
        json.dump(status, open(path, "w"), indent=1)
        print("baseline written:", path)
    sys.exit(1 if lost and not accept else 0)


if __name__ == "__main__":
    if sys.argv[1:2] == ["make"]:
        make()
    elif sys.argv[1:2] == ["check"] and len(sys.argv) > 2:
        check(sys.argv[2:])
    else:
        sys.exit(__doc__)
