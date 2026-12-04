"""Task 5: the swarm runner, with a fake model that answers with the reference ports (no API spend;
Mojo builds and the judge run for real).

- all_chunks_sent_at_once: every call of the first round starts before any ends.
- callees_in_context: with --context contract+callees a chunk's prompt holds its callees' C++.
- one_broken_chunk_is_repaired: a reply that breaks one chunk fails it in round 0, and round 1
  sends only that chunk back and gets the slice to 100%.
- rename_round_trips: with --rename the model sees placeholders in the contract and the C++, never
  a slice name, and its placeholder replies map back to 100%.
- extract_keeps_every_reference: every reference chunk survives reply cleaning unchanged.
- duplicates_are_dropped: replies that redefine contract types and other functions, or wrap the
  method in its struct, still glue to 100%.

Run in WSL: evolve/swarm/run.sh python3 evolve/swarm/test_swarm.py [test ...]
"""
import json, os, re, shutil, sys, tempfile, time

SW = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SW)
import swarm  # noqa: E402
import judge as J  # noqa: E402


class Fake:
    """Answers each call with the reference port of the chunk its prompt ports."""

    def __init__(self, slice_, rename=False, style="signatures", wrap=None, delay=0.0):
        self.S = J.Slice(slice_)
        self.ref = self.S.reference()
        self.R = swarm.Rename(self.S, swarm.contract_view(self.S, style), rename)
        self.by_cpp = {self.R.show(c["cpp"]): f for f, c in self.S.fns.items()}
        self.wrap, self.delay = wrap or (lambda fid, code, brief: code), delay
        self.prompts, self.times = [], []

    def __call__(self, model, effort, brief, local=None, s=None, names=(), system=None):
        start = time.time()
        self.prompts.append(brief)
        cpp = brief.rsplit("C++ to port:\n", 1)[-1]
        fid = self.by_cpp[cpp]
        time.sleep(self.delay)
        code = self.wrap(fid, self.R.show(self.ref[fid]), brief)
        self.times.append((start, time.time()))
        return code, dict(prompt=100, completion=50, cached=0, cache_write=0, reasoning=0, cost_usd=0.0), "stop"


def run(fake, slice_, *flags):
    swarm.api_run.call = fake
    tmp = tempfile.mkdtemp(prefix="swarm-test-", dir=SW)
    try:
        return swarm.main(["0", "T", "--slice", slice_, "--run-dir", os.path.relpath(tmp, swarm.api_run.REPO), *flags])
    finally:
        shutil.rmtree(tmp)


def full(ind):
    return ind["kpis"]["glued_share"] == 1.0 and ind["kpis"]["entry"][0] == ind["kpis"]["entry"][1] > 0


def all_chunks_sent_at_once():
    f = Fake("extended_hi", delay=0.5)
    ind = run(f, "extended_hi")
    starts, ends = [a for a, _ in f.times], [b for _, b in f.times]
    assert len(f.times) == len(f.S.fns), (len(f.times), len(f.S.fns))
    assert max(starts) < min(ends), "a call started after another had finished"
    assert full(ind), ind["kpis"]
    print(f"ok all_chunks_sent_at_once: {len(starts)} calls overlap; reference replies glue to 100%")


def callees_in_context():
    f = Fake("extended_hi")
    run(f, "extended_hi", "--context", "contract+callees", "--repair", "0")
    S = f.S
    fid = next(k for k, c in S.fns.items() if c["callees"])
    p = next(p for p in f.prompts if p.rsplit("C++ to port:\n", 1)[-1] == S.fns[fid]["cpp"])
    for k in S.fns[fid]["callees"]:
        assert S.fns[k]["cpp"] in p, f"{fid}'s prompt lacks the C++ of {k}"
    plain = Fake("extended_hi")
    run(plain, "extended_hi")
    assert not any("which it calls" in p for p in plain.prompts)
    print(f"ok callees_in_context: {fid}'s prompt holds the C++ of {len(S.fns[fid]['callees'])} callees; none without the gene")


def one_broken_chunk_is_repaired():
    bad = "EnergyPlus::ExtendedHI::pvstar"

    def wrap(fid, code, brief):
        if fid == bad and not brief.startswith("This Mojo port"):
            return code.replace("return 0.0", "retrun 0.0", 1)
        return code

    f = Fake("extended_hi", wrap=wrap)
    ind = run(f, "extended_hi", "--repair", "1")
    r0, r1 = ind["rounds"][0], ind["rounds"][1]
    assert bad in r0["failing"], r0["failing"]
    assert r1["calls"] == len(r0["failing"]), (r1["calls"], r0["failing"])
    assert full(ind), ind["kpis"]
    print(f"ok one_broken_chunk_is_repaired: round 0 failed {r0['failing']}, round 1 sent {r1['calls']} call(s), 100% after")


def rename_round_trips():
    f = Fake("csv_parser", rename=True)
    ind = run(f, "csv_parser", "--rename", "--context", "contract+callees+callers")
    names = set()
    for c in f.S.chunks:
        if c["kind"] == "function":
            names.add(c["name"])
    leaked = sorted(n for n in names if any(re.search(rf"\b{re.escape(n)}\b", p) for p in f.prompts))
    assert not leaked, f"slice names visible in prompts: {leaked}"
    assert full(ind), ind["kpis"]
    print(f"ok rename_round_trips: {len(f.R.fwd)} names placeholdered; no function name in any prompt; 100% after mapping back")


def duplicates_are_dropped():
    S = J.Slice("csv_parser")
    contract = open(os.path.join(SW, "slices", "csv_parser", "contract.mojo"), encoding="utf-8").read()
    token = re.search(r"^@fieldwise_init\nstruct Token.*?(?=^\S)", contract, re.M | re.S) or \
        re.search(r"^struct Token.*?(?=^\S)", contract, re.M | re.S)
    other = {f: c for f, c in S.fns.items()}
    n = [0]

    def wrap(fid, code, brief):
        n[0] += 1
        c = S.fns[fid]
        if n[0] % 2:  # inside its struct, with a duplicate type
            body = "\n".join(("    " + l) if l else l for l in code.splitlines())
            return f"from emberjson import Value\n\n{token.group(0)}\n\nstruct {c['owner']}:\n{body}\n"
        k = next(k for k in other if k != fid)  # another function's stub, and a fence
        return f"```mojo\nfrom emberjson import Value\n\n{code}\n\n{C_stub(S, k)}```\n"

    f = Fake("csv_parser", wrap=wrap)
    ind = run(f, "csv_parser")
    assert full(ind), ind["kpis"]
    print("ok duplicates_are_dropped: replies with a duplicate Token, a wrapping struct or another function glue to 100%")


def budget_refuses_a_round():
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


def extract_keeps_every_reference():
    """No build: every reference chunk of every slice (multi-line signatures, generic parameters,
    decorators, overloads) comes out of extract() as it went in."""
    n = 0
    for sl in ("extended_hi", "csv_parser", "idf_parser"):
        S = J.Slice(sl)
        for f, code in S.reference().items():
            got = swarm.extract(S, f, code)
            lines = lambda t: [l.rstrip() for l in t.splitlines() if l.strip()]  # blank lines may differ
            assert got is not None and lines(got) == lines(code), (f, (got or "")[:300])
            n += 1
    print(f"ok extract_keeps_every_reference: {n} reference chunks round-trip")


def C_stub(S, k):
    return swarm.C.stub(S.fns[k])


TESTS = [extract_keeps_every_reference, budget_refuses_a_round, failed_call_and_empty_repair, all_chunks_sent_at_once, callees_in_context, one_broken_chunk_is_repaired, rename_round_trips, duplicates_are_dropped]

if __name__ == "__main__":
    want = sys.argv[1:]
    for t in TESTS:
        if not want or t.__name__ in want:
            t()
