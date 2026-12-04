import os

D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def edit(p, pairs):
    p = os.path.join(D, p)
    s = open(p, encoding="utf-8").read()
    for a, b in pairs:
        assert s.count(a) == 1, (p, a[:80])
        s = s.replace(a, b)
    open(p, "w", encoding="utf-8", newline="\n").write(s)


edit("judge.py", [
    ('''    exe = os.path.join(work, "drv")
    try:
        b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                            "--fp-mode", "contract=off", "-I", work, os.path.join(work, main), "-o", exe],
                           capture_output=True, text=True, timeout=timeout, stdin=subprocess.DEVNULL)
    except subprocess.TimeoutExpired:
        return None, f"mojo build timed out after {timeout} s", work''',
     '''    exe = os.path.join(work, "drv")
    for attempt in range(2):  # a timeout is the machine's, not the chunk's: one retry before it counts
        try:
            b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                                "--fp-mode", "contract=off", "-I", work, os.path.join(work, main), "-o", exe],
                               capture_output=True, text=True, timeout=timeout, stdin=subprocess.DEVNULL)
            break
        except subprocess.TimeoutExpired:
            if attempt:
                return None, f"judge: mojo build timed out twice after {timeout} s", work'''),
    ('''            r = subprocess.run([exe, str(k), str(n)], capture_output=True, text=True, timeout=RUN_TIMEOUT,''',
     '''            # RUN_TIMEOUT for the first case and 2 s for each later one: a slow, correct batch is
            # not cut short at a fixed limit; the case running at the limit is the one blamed.
            r = subprocess.run([exe, str(k), str(n)], capture_output=True, text=True, timeout=RUN_TIMEOUT + 2 * (n - k),'''),
])

edit("test_judge.py", [
    ('''if __name__ == "__main__":
    for n in sys.argv[1:] or ["extended_hi", "csv_parser", "idf_parser"]:
        unported_stubs_fail_everything(n)
        one_bad_chunk_costs_one_function(n)''',
     '''def missing_chunk_costs_one_function(name):
    """A function with no chunk gets the stand-in a broken one gets: its callers still pass, it
    scores 0, and the end-to-end score does not count as clean."""
    S = judge.Slice(name)
    files = judge.load_dir(os.path.join(SW, "slices", name, "ref"))
    victim = next(f for f in S.fns if S.fns[f]["callers"])
    del files[victim]
    r = judge.judge(name, files, isolated_too=False)
    others = {k: v for k, v in r["glued"].items() if k != victim and v[0] != v[1]}
    assert r["glued"][victim][0] == 0 and not others, (r["glued"][victim], others)
    assert r["missing"] == [victim] and r["entry_clean"][0] == 0, (r["missing"], r["entry_clean"])
    print(f"ok {name}: a missing {victim} costs that function only; entry not clean")


if __name__ == "__main__":
    for n in sys.argv[1:] or ["extended_hi", "csv_parser", "idf_parser"]:
        unported_stubs_fail_everything(n)
        one_bad_chunk_costs_one_function(n)
        missing_chunk_costs_one_function(n)'''),
])

edit("test_swarm.py", [
    ('''def extract_keeps_every_reference():''',
     '''def budget_refuses_a_round():
    """A round whose estimate passes the budget is not sent at all: calls in flight cannot stop."""
    f = Fake("extended_hi")
    ind = run(f, "extended_hi", "--budget-usd", "0.0000001")
    assert not f.prompts and ind["stopped"] and ind["kpis"]["glued_share"] == 0.0, (len(f.prompts), ind["stopped"])
    print("ok budget_refuses_a_round: no call sent when the first round may pass the budget")


def failed_call_and_empty_repair():
    """A call that fails (HTTP error: api_run.call exits) costs its chunk, not the run; a repair
    reply with no def keeps the code it was asked to fix."""
    lost, bad = "EnergyPlus::ExtendedHI::Qv", "EnergyPlus::ExtendedHI::pvstar"

    def wrap(fid, code, brief):
        repair = brief.startswith("This Mojo port")
        if fid == lost and not repair:
            raise SystemExit("https://openrouter.ai 429: rate limited")
        if fid == bad:
            return "Sorry, I cannot help with that." if repair else code.replace("return 0.0", "retrun 0.0", 1)
        return code

    f = Fake("extended_hi", wrap=wrap)
    ind = run(f, "extended_hi", "--repair", "1")
    failed = [c for c in ind["calls"] if str(c["finish"]).startswith("call failed")]
    assert len(failed) == 1 and failed[0]["key"] == lost, failed
    assert ind["rounds"][0]["glued"][lost][0] == 0 and lost not in ind["rounds"][-1]["failing"], ind["rounds"]
    assert ind["kpis"]["failures_by_cause"].get(bad) == "build", ind["kpis"]["failures_by_cause"]
    print("ok failed_call_and_empty_repair: a failed call loses one chunk, repaired next round; an empty repair keeps the code")


def extract_keeps_every_reference():'''),
    ('''TESTS = [extract_keeps_every_reference, all_chunks_sent_at_once,''',
     '''TESTS = [extract_keeps_every_reference, budget_refuses_a_round, failed_call_and_empty_repair, all_chunks_sent_at_once,'''),
])
print("ok")
