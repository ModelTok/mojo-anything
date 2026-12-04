#!/usr/bin/env python3
"""Run one swarm genome over a slice (swarm benchmark, Task 5).

Usage: evolve/swarm/swarm.py <gen> <id> --slice extended_hi [--model M] [--effort low] [--context contract]
           [--contract-style signatures] [--repair 0..2] [--final-agent] [--rename] [--pack-core] [--pack-lang]
           [--short] [--sort price] [--budget-usd 0.25] [--dry-run]

Every function of the slice is a chunk; all chunks go to the model at once, one call each, with
the slice's Mojo contract (every type in full, every function's signature) and, by the `context`
gene, the C++ of the functions a chunk calls (and of its callers). The replies are glued and
judged (judge.py: isolated, callees replayed, and glued). Up to `repair` rounds send each failing
chunk back, again all at once, with its errors and the errors of the functions it calls; the
`final_agent` then gets the whole glued module and the failures left, in one call.

Writes evolve/swarm-gen<gen>/<id>/individual.json: the genome, one entry per round (calls,
usage, cost, isolated and glued scores, failing functions) and the KPIs: the share of functions
passing glued (objective 1), USD per 1k correct Mojo tokens (2) and efficiency, correct Mojo tokens
over output tokens (3), plus failures by cause.
"""
import argparse, concurrent.futures as cf, json, os, re, sys, threading, time

SW = os.path.dirname(os.path.abspath(__file__))
EV = os.path.dirname(SW)
sys.path.insert(0, SW)
sys.path.insert(0, EV)
_argv, sys.argv = sys.argv, sys.argv[:1]
import api_run  # noqa: E402
sys.argv = _argv
import contract as C  # noqa: E402
import judge as J  # noqa: E402

WORD = re.compile(r"\b[A-Za-z_]\w*\b")
DEF = re.compile(r"^def\s+(\w+)\s*[\[(]")
TOP = re.compile(r"^(def|struct|comptime|alias|trait|fn|var)\b\s*(\w+)?")
MARK = "#### FUNCTION "


def src_tokens(text):
    """api_run's estimate of a text's tokens, and the unit of the output cap."""
    return round(len(text + "\n") / 3.5)


# ---------------------------------------------------------------- the rename gene

class Rename:
    """One placeholder map for the whole slice: every name the contract declares (types, fields,
    enum members, functions, parameters) becomes q<k>, in the contract, in every chunk's C++ and in
    the errors shown; replies are mapped back. Locals the C++ declares keep their names."""

    def __init__(self, S, contract_text, on):
        self.fwd, self.back = {}, {}
        if not on:
            return
        names = []
        for c in S.chunks:
            if c["kind"] == "type":
                names.append(c["mojo_name"])
                names += re.findall(r"^    var (\w+):", c["code"], re.M)
                names += re.findall(r"^    comptime (\w+) =", c["code"], re.M)
            else:
                names.append(c["name"])
                names += [p["name"] for p in c["params"]]
        taken = set(WORD.findall(contract_text + "".join(c.get("cpp", "") for c in S.chunks)))
        k = 0
        for n in dict.fromkeys(names):
            if n in ("self", "state") or n.startswith("__"):
                continue
            k += 1
            while f"q{k}" in taken:
                k += 1
            self.fwd[n], self.back[f"q{k}"] = f"q{k}", n

    def show(self, text):
        return WORD.sub(lambda w: self.fwd.get(w.group(0), w.group(0)), text) if self.fwd else text

    def real(self, text):
        return WORD.sub(lambda w: self.back.get(w.group(0), w.group(0)), text) if self.back else text


# ---------------------------------------------------------------- prompts

def contract_view(S, style):
    """The contract the agents see: contract.mojo, with each function's one-line C++ summary above
    its signature for the `summary` style."""
    text = open(os.path.join(SW, "slices", S.name, "contract.mojo"), encoding="utf-8").read()
    if style != "summary":
        return text
    for c in S.fns.values():
        if c["summary"]:
            first = c["signature"].splitlines()[0].strip()
            text = re.sub(rf"^(\s*)({re.escape(first)})", lambda m: f"{m.group(1)}# {c['summary']}\n{m.group(1)}{m.group(2)}",
                          text, count=1, flags=re.M)
    return text


def where(c):
    if c["owner"]:
        return (f"It is a method of struct `{c['owner']}`: write the `def` unindented, outside any struct, "
                f"exactly as the contract gives it (call other methods through `self.` or `{c['owner']}.`).")
    return "It is a free function: write the `def` exactly as the contract gives it."


def brief(S, fid, contract_text, context, R):
    c = S.fns[fid]
    parts = [f"Port this C++ function to Mojo 1.2 as one `def`, `{c['mojo_name'].split('~')[0]}`, that fits the module's "
             f"contract below. {where(c)} Reply with the imports it needs and that one `def` only: no struct, no "
             "other function and nothing the contract already defines. Put any helper inside the function.",
             "Contract (module.mojo; every function in it exists with this signature, its body written by someone "
             "else at the same time):\n" + contract_text]
    if context in ("contract+callees", "contract+callees+callers"):
        for k in c["callees"]:
            parts.append(f"C++ of {S.fns[k]['name']}, which it calls:\n{S.fns[k]['cpp']}")
    if context == "contract+callees+callers":
        for k in c["callers"]:
            parts.append(f"C++ of {S.fns[k]['name']}, which calls it:\n{S.fns[k]['cpp']}")
    parts.append(f"C++ to port:\n{c['cpp']}")
    return R.show("\n\n".join(parts))


def errors_of(S, fid, res):
    """What the judge says about one function, for a repair prompt."""
    out = []
    for k in (fid, f"glued:{fid}"):
        if res["build_errors"].get(k):
            out.append(f"Build error ({'alone' if k == fid else 'glued'}):\n{res['build_errors'][k][:1200]}")
    g, i = res["glued"].get(fid, [0, 0]), res["isolated"].get(fid, [0, 0])
    out.append(f"Cases passed: {g[0]}/{g[1]} glued, {i[0]}/{i[1]} with its callees replayed from the C++.")
    fails = res["fails"].get(fid) or res.get("isolated_fails", {}).get(fid) or []
    if fails:
        out.append("Failing cases:\n" + json.dumps(fails, ensure_ascii=False)[:1500])
    return "\n".join(out)


def repair_brief(S, fid, code, res, contract_text, context, R):
    c = S.fns[fid]
    parts = [f"This Mojo port of the C++ function below, `{c['mojo_name'].split('~')[0]}`, is wrong. {where(c)} "
             "Reply with the imports it needs and the whole fixed `def` only.",
             "Your code:\n" + (code or "(missing: the earlier reply held no such def)"),
             errors_of(S, fid, res)]
    bad_callees = [k for k in c["callees"] if res["glued"].get(k, [0, 0])[0] < res["glued"].get(k, [0, 1])[1]]
    for k in bad_callees:
        parts.append(f"It calls {S.fns[k]['mojo_name'].split('~')[0]}, which fails too:\n" + errors_of(S, k, res))
    parts.append("Contract:\n" + contract_text)
    if context in ("contract+callees", "contract+callees+callers"):
        for k in c["callees"]:
            parts.append(f"C++ of {S.fns[k]['name']}, which it calls:\n{S.fns[k]['cpp']}")
    parts.append(f"C++ to port:\n{c['cpp']}")
    return R.show("\n\n".join(parts))


def final_targets(S, failing):
    """The final agent's marker per failing chunk: its Mojo name, with ~k for an overload."""
    return {S.fns[f]["mojo_name"]: f for f in failing}


def final_brief(S, module, res, failing, R):
    parts = [f"This Mojo module ports a C++ module function by function; {len(failing)} functions still fail. Fix "
             f"them. Reply with each function you change preceded by the marker line given for it below, exactly "
             f"`{MARK}<name>` (an overload keeps its ~k), then its whole `def` unindented; nothing else.",
             "Module:\n" + module]
    for fid in failing:
        parts.append(f"{MARK}{S.fns[fid]['mojo_name']}\n" + errors_of(S, fid, res) +
                     f"\nC++:\n{S.fns[fid]['cpp']}")
    return R.show("\n\n".join(parts))


# ---------------------------------------------------------------- replies

def blocks(text):
    """Top-level blocks of a reply: (kind, name, lines), decorators kept with what follows."""
    out, cur, pending, in_str = [], None, [], False
    for line in text.splitlines():
        inside = cur is not None and (in_str or line[:1] in (")", "]", "#"))  # a string, a signature's end, a comment
        if line.count('"""') % 2:
            in_str = not in_str
        if line and not line[0].isspace() and not inside:
            if line.startswith("@"):
                pending.append(line)
                continue
            if C.IMPORT.match(line.strip()):
                out.append(("import", None, pending + [line]))
                pending, cur = [], None
                continue
            m = TOP.match(line)
            cur = [m.group(1), m.group(2), pending + [line]] if m else ["other", None, pending + [line]]
            pending = []
            out.append(cur)
            continue
        if cur is not None:
            cur[2].append(line)
    return [(k, n, ls) for k, n, ls in out]


def dedent_def(lines):
    pad = len(lines[0]) - len(lines[0].lstrip())
    return [l[pad:] if l[:pad].isspace() or not l.strip() else l for l in lines]


def extract(S, fid, reply):
    """The chunk file for `fid` from a model's reply: its imports and the one `def` named as the
    contract names it. A def inside `struct <Owner>` is taken out of the struct; everything else
    the contract defines (types, other functions, constants) or the reply adds at top level is
    dropped, so a duplicate definition cannot break the glue. None when the reply holds no such def."""
    c = S.fns[fid]
    name = C.ident(c["name"])
    text = api_run.clean(reply)
    imports, found = [], None
    for kind, n, lines in blocks(text):
        if kind == "import":
            imports += lines
        elif kind == "def" and n == name and found is None:
            found = lines
        elif kind == "struct" and n == c["owner"] and found is None:
            body = lines[1:]
            for i, l in enumerate(body):
                s = l.strip()
                if DEF.match(s) and DEF.match(s).group(1) == name:
                    pad = len(l) - len(l.lstrip())
                    j = i
                    while j > 0 and body[j - 1].strip().startswith("@"):
                        j -= 1
                    k = i + 1
                    while k < len(body) and (not body[k].strip() or len(body[k]) - len(body[k].lstrip()) > pad):
                        k += 1
                    found = dedent_def(body[j:k])
                    break
    if found is None:
        return None
    # The contract's `@staticmethod` is part of the signature agents are told to copy; models drop
    # it, and Mojo's error ("'self' argument must have type 'Self'") does not say why (owner, 2026-11-30).
    if c["signature"].lstrip().startswith("@staticmethod") and not any(l.strip() == "@staticmethod" for l in found):
        found = ["@staticmethod"] + list(found)
    imports = [l for l in dict.fromkeys(imports) if "import" in l]
    return "\n".join(imports + ([""] if imports else []) + [l.rstrip() for l in found]).strip("\n") + "\n"


def split_final(text):
    out = {}
    for part in text.split(MARK)[1:]:
        head, _, body = part.partition("\n")
        out[head.strip()] = body
    return out


# ---------------------------------------------------------------- running

class Ledger:
    def __init__(self, budget):
        self.budget, self.calls, self.lock = budget, [], threading.Lock()

    def spent(self):
        return sum((c["usage"].get("cost_usd") or 0) for c in self.calls)

    def add(self, rec):
        with self.lock:
            self.calls.append(rec)


def run_calls(jobs, o, system, ledger, outdir, tag):
    """jobs: {key: (brief, cap)}; all at once, one call each. Returns {key: reply text}."""
    replies = {}

    def one(key, text, cap):
        start = time.time()
        try:
            reply, usage, finish = api_run.call(o.model, o.effort, text, None, dict(o.s, max_tokens=cap), (), system)
        except BaseException as e:  # api_run.call exits on an HTTP error; one failed call must not end the run
            reply, usage, finish = "", dict(prompt=0, completion=0, cached=0, cache_write=0, reasoning=0, cost_usd=0.0), \
                f"call failed: {type(e).__name__}: {str(e)[:300]}"
        ledger.add(dict(key=key, round=tag, usage=usage, finish=finish, start=start, end=time.time(),
                        brief_tokens=src_tokens(text)))
        open(os.path.join(outdir, f"reply-{tag}-{J.chunk_file(key)[:-5]}.txt"), "w", encoding="utf-8").write(reply)
        return key, reply

    if not jobs:
        return replies
    # A round is up to len(jobs) calls in flight at once, so it is refused unless its whole
    # estimate (input at list price, every output cap) still fits the budget.
    if ledger.spent() + round_estimate(o, system, jobs) > o.budget_usd:
        return None
    with cf.ThreadPoolExecutor(len(jobs)) as ex:
        for key, reply in ex.map(lambda kv: one(kv[0], *kv[1]), jobs.items()):
            replies[key] = reply
    return replies


def round_estimate(o, system, jobs):
    info = api_run.model_info(o.model) or {}
    pin, pout = (float((info.get("pricing") or {}).get(k) or 0) for k in ("prompt", "completion"))
    return sum((src_tokens(system) + src_tokens(t)) * pin + cap * pout for t, cap in jobs.values())


def failing_of(res):
    return [f for f, (p, t) in res["glued"].items() if p < t]


def summary(res):
    return dict(isolated={f: v for f, v in res["isolated"].items()}, glued={f: v for f, v in res["glued"].items()},
                swapped=res["swapped"], entry=res["entry"], failing=failing_of(res))


def causes(S, res, files):
    """Each failing function's cause: missing (no def in the replies), build (it did not build),
    cascade (right alone, wrong with the real callees), state (only fields or state differ), logic."""
    out = {}
    for f in failing_of(res):
        iso = res["isolated"].get(f, [0, 0])
        why = " ".join(x["why"] for x in res["fails"].get(f, []))
        if f not in files:
            out[f] = "missing"
        elif f in res["swapped"] or f in res["build_errors"]:
            out[f] = "build"
        elif iso[1] and iso[0] == iso[1]:
            out[f] = "cascade"
        elif why and all(w.startswith(("field ", "state ")) for w in (x["why"] for x in res["fails"].get(f, []))):
            out[f] = "state"
        else:
            out[f] = "logic"
    return out


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("gen", type=int)
    ap.add_argument("id")
    ap.add_argument("--slice", required=True)
    ap.add_argument("--model", default="deepseek/deepseek-v4.1-flash")
    ap.add_argument("--effort", default="none", help="reasoning effort; 'default' sends none")
    ap.add_argument("--context", default="contract", choices=["contract", "contract+callees", "contract+callees+callers"])
    ap.add_argument("--contract-style", default="signatures", choices=["signatures", "summary"])
    ap.add_argument("--repair", type=int, default=0, choices=[0, 1, 2])
    ap.add_argument("--final-agent", action="store_true")
    ap.add_argument("--rename", action="store_true")
    ap.add_argument("--pack-core", action="store_true")
    ap.add_argument("--pack-lang", action="store_true")
    ap.add_argument("--pack-lang-file", help="the C++ pack read from this file (relative to the repo)")
    ap.add_argument("--short", action="store_true")
    ap.add_argument("--sort", choices=["price", "throughput", "latency"])
    ap.add_argument("--temperature", type=float, default=0.0)
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--budget-usd", type=float, default=0.25)
    ap.add_argument("--run-dir", help="write here (relative to the repo) instead of evolve/swarm-gen<gen>/")
    ap.add_argument("--dry-run", action="store_true", help="print the calls and their token estimates; send nothing")
    o = ap.parse_args(argv)
    if o.effort == "default":
        o.effort = None
    if o.pack_lang_file:
        api_run.PACK_FILE["cpp"] = os.path.join(api_run.REPO, o.pack_lang_file)
    o.s = dict(temperature=o.temperature, seed=o.seed, sort=o.sort)
    system = api_run.system_for("cpp", o.pack_core, o.pack_lang or bool(o.pack_lang_file))
    if o.short:
        system += "\n\n" + api_run.SHORT

    S = J.Slice(o.slice)
    contract_text = contract_view(S, o.contract_style)
    R = Rename(S, contract_text, o.rename)
    caps = {f: 2 * src_tokens(c["cpp"]) + 64 for f, c in S.fns.items()}
    jobs = {f: (brief(S, f, contract_text, o.context, R), caps[f]) for f in S.fns}
    if o.dry_run:
        est_in = sum(src_tokens(system) + src_tokens(t) for t, _ in jobs.values())
        print(json.dumps(dict(slice=o.slice, calls=len(jobs), input_tokens_est=est_in, output_cap=sum(caps.values()),
                              repair_rounds=o.repair, final_agent=o.final_agent)))
        return None

    run_dir = os.path.join(api_run.REPO, o.run_dir) if o.run_dir else os.path.join(EV, f"swarm-gen{o.gen}")
    outdir = os.path.join(run_dir, o.id)
    os.makedirs(os.path.join(outdir, "chunks"), exist_ok=True)
    ledger, files, seen, rounds, stopped = Ledger(o.budget_usd), {}, {}, [], None
    t0 = time.time()

    def take(fid, reply, keep=False):
        """keep: a repair or final reply with no def leaves the chunk it was asked to fix."""
        seen[fid] = reply
        got = extract(S, fid, R.real(reply))
        if got is not None:
            files[fid] = got
        elif not keep:
            files.pop(fid, None)

    def judge_round(tag, n_calls_before):
        res = J.judge(o.slice, files)
        new = ledger.calls[n_calls_before:]
        rounds.append(dict(round=tag, calls=len(new), seconds=round(time.time() - t0, 1),
                           usage={k: sum((c["usage"].get(k) or 0) for c in new) for k in ("prompt", "completion", "cached", "reasoning", "cost_usd")},
                           cost_usd=round(sum((c["usage"].get("cost_usd") or 0) for c in new), 6), **summary(res)))
        return res

    replies = run_calls(jobs, o, system, ledger, outdir, "r0")
    if replies is None:
        stopped = f"budget {o.budget_usd} USD reached after {ledger.spent():.4f}"
    for f, rep in (replies or {}).items():
        take(f, rep)
    res = judge_round("swarm", 0)
    for k in range(1, o.repair + 1):
        failing = failing_of(res)
        if not failing:
            break
        before = len(ledger.calls)
        rj = {f: (repair_brief(S, f, files.get(f, ""), res, contract_text, o.context, R), caps[f]) for f in failing}
        replies = run_calls(rj, o, system, ledger, outdir, f"r{k}")
        if replies is None:
            stopped = f"budget {o.budget_usd} USD reached after {ledger.spent():.4f}"
            break
        for f, rep in replies.items():
            take(f, rep, keep=True)
        res = judge_round(f"repair{k}", before)
    if o.final_agent and failing_of(res) and not stopped:
        failing = failing_of(res)
        module, _ = C.assemble(S.chunks, files, S.header)
        before = len(ledger.calls)
        cap = sum(caps[f] for f in failing)
        replies = run_calls({"final": (final_brief(S, module, res, failing, R), cap)}, o, system, ledger, outdir, "final")
        if replies is None:
            stopped = f"budget {o.budget_usd} USD reached after {ledger.spent():.4f}"
        else:
            by_name = final_targets(S, failing)
            for name, body in split_final(R.real(replies["final"])).items():
                if name in by_name:
                    take(by_name[name], body, keep=True)
            res = judge_round("final", before)

    for f, code in files.items():
        open(os.path.join(outdir, "chunks", J.chunk_file(f)), "w", encoding="utf-8").write(code)
    passing = [f for f, (p, t) in res["glued"].items() if t and p == t]
    correct_tokens = sum(src_tokens(files[f]) for f in passing if f in files)
    out_tokens = sum(c["usage"].get("completion") or 0 for c in ledger.calls)
    cost = ledger.spent()
    cases = [sum(p for p, _ in res["glued"].values()), sum(t for _, t in res["glued"].values())]
    genome = dict(model=o.model, effort=o.effort, pack_core=o.pack_core, pack_lang=o.pack_lang or bool(o.pack_lang_file),
                  cpp_pack=os.path.basename(o.pack_lang_file) if o.pack_lang_file else ("from-cpp.md" if o.pack_lang else None),
                  short=o.short, sort=o.sort, rename=o.rename, context=o.context, contract_style=o.contract_style,
                  repair=o.repair, final_agent=o.final_agent, temperature=o.temperature, seed=o.seed, budget_usd=o.budget_usd)
    ind = dict(generation=o.gen, id=o.id, slice=o.slice, genome=genome, rounds=rounds, stopped=stopped,
               calls=[{k: v for k, v in c.items() if k not in ("start", "end")} | dict(seconds=round(c["end"] - c["start"], 2))
                      for c in ledger.calls],
               kpis=dict(glued_share=round(len(passing) / len(S.fns), 4), functions_passing=len(passing), functions=len(S.fns),
                         cases_passed=cases[0], cases=cases[1], case_share=round(cases[0] / max(cases[1], 1), 4),
                         isolated_share=round(sum(1 for p, t in res["isolated"].values() if t and p == t) / len(S.fns), 4),
                         entry=res["entry"], correct_tokens=correct_tokens, output_tokens=out_tokens,
                         usd_per_1k_correct=round(1000 * cost / correct_tokens, 6) if correct_tokens else None,
                         efficiency=round(correct_tokens / out_tokens, 4) if out_tokens else 0.0,
                         cost_usd=round(cost, 6), seconds=round(time.time() - t0, 1),
                         failures_by_cause=causes(S, res, files),
                         failing_after_round=[len(r["failing"]) for r in rounds]))
    tmp = os.path.join(outdir, "individual.json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(ind, f, indent=1, ensure_ascii=False)
    os.replace(tmp, os.path.join(outdir, "individual.json"))
    print(json.dumps(dict(id=o.id, slice=o.slice, **{k: ind["kpis"][k] for k in
                                                     ("glued_share", "case_share", "usd_per_1k_correct", "efficiency", "cost_usd",
                                                      "failing_after_round")}, stopped=stopped)))
    return ind


if __name__ == "__main__":
    main()
