#!/usr/bin/env python3
"""Build evolve/runs.json: every generation's inputs, settings, outputs and KPIs in one file.

Measured values (agent tokens, tool calls, durations, build results) are entered here as they
were reported; code metrics are computed from the candidate files. Later generations append to
GENERATIONS (or write evolve/gen<N>/run.json in the same shape, which is merged in).
"""
import glob, hashlib, json, os, re

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EV = os.path.join(REPO, "evolve")


def pure(text):
    text = re.sub(r'^\s*(""".*?"""|\'\'\'.*?\'\'\')\s*$', "", text, flags=re.S | re.M)
    return [l for l in text.splitlines() if l.strip() and not l.strip().startswith(("#", "//"))]


def tok(lines):
    return round(len("\n".join(lines) + "\n") / 3.5)


RUST = open(os.path.join(REPO, "src", "mcp_prompts.rs"), encoding="utf-8").read()
RUST_CODE = [l for l in pure(re.sub(r"/\*.*?\*/", "", RUST, flags=re.S))]

SPEC = open(os.path.join(EV, "spec_mcp_prompts.md"), encoding="utf-8").read() if os.path.exists(os.path.join(EV, "spec_mcp_prompts.md")) else None

BRIEF_POINTERS = (
    "Port one Rust module to Mojo. Output code only: no comments, no docstrings, no explanations in the file, "
    "and a one-line final reply. [WSL helper; source src/mcp_prompts.rs; target signatures list() and "
    "get(name, arguments_json); byte-identical literals; JSON via json.mojo/json_text.mojo or Python interop; "
    "compile check with mojo build --Werror; reply 'done <N> lines'.]"
)
PREFIX = {
    "short": "Code only: no comments, no docstrings. Fewest lines: one string literal rather than concatenations "
             "where possible, no helper used once, parse the arguments JSON once.",
    "self_write": "Write it with the Write tool to evolve/gen1/B/mcp_prompts.mojo, then compile once; fix any error "
                  "other than 'no main function'. Reply 'done'. Do not read any other file.",
    "external_write": "Write one Mojo file in a single Write call, then reply 'done'. Do not read files, do not run "
                      "commands: an external judge compiles and tests it.",
    "reply": "Reply with one Mojo file and nothing else: no tools, no prose, no markdown fence. An external judge "
             "compiles and tests it.",
    "lean_rules": "Do not fetch anything. Mojo 1.2 rules: functions are `def`; no f-strings; String(s[byte=a:b]); "
                  "s.find(x) is -1 when absent; String(s.strip()); a List is not implicitly copyable; --Werror "
                  "rejects a variable assigned then overwritten before use.",
}

GENOME_KEYS = ["agent", "model", "context", "verify", "channel", "style", "batch", "rules_in_brief"]


def ind(gen, id, genome, brief, runs, candidate, cases_passed, notes=""):
    return dict(generation=gen, id=id, genome=dict(zip(GENOME_KEYS, genome)), brief=brief,
                runs=runs, candidate=candidate, cases_passed=cases_passed, notes=notes)


def run(tokens, tools, seconds, build, error=None, estimated=False):
    r = dict(agent_tokens=tokens, tool_calls=tools, seconds=seconds, build=build)
    if error:
        r["build_error"] = error
    if estimated:
        r["tokens_estimated"] = True
    return r


INDIVIDUALS = [
    ind(0, "0", ["general-purpose", "opus", "read", "self", "write", "terse", 1, False],
        {"parts": ["pointers"]}, [run(102486, 12, 115, "pass")], "evolve/gen0/mcp_prompts.mojo", 16),
    ind(1, "A", ["general-purpose", "opus", "read", "self", "write", "terse", 1, False],
        {"parts": ["pointers"]}, [run(102464, 10, 96.4, "pass")], "evolve/gen1/A/mcp_prompts.mojo", 16,
        "control: gen 0's brief again"),
    ind(1, "B", ["general-purpose", "opus", "inline", "self", "write", "short", 1, False],
        {"parts": ["short", "self_write", "spec"]}, [run(96125, 6, 81.4, "pass")], "evolve/gen1/B/mcp_prompts.mojo", 16),
    ind(1, "C", ["general-purpose", "opus", "inline", "external", "write", "short", 1, False],
        {"parts": ["external_write", "short", "spec"]},
        [run(92510, 1, 39.3, "fail", "List constructor: missing required argument 'copy'"), run(95741, 3, 36.9, "pass")],
        "evolve/gen1/C/mcp_prompts.mojo", 16),
    ind(1, "D", ["general-purpose", "opus", "inline", "external", "reply", "short", 1, False],
        {"parts": ["reply", "short", "spec"]}, [run(73634, 0, 33.4, "pass")], "evolve/gen1/D/mcp_prompts.mojo", 16),
    ind(1, "E", ["general-purpose", "sonnet", "inline", "external", "reply", "short", 1, False],
        {"parts": ["reply", "short", "spec"]}, [run(72695, 0, 18.7, "pass")], "evolve/gen1/E/mcp_prompts.mojo", 16),
    ind(1, "F", ["general-purpose", "haiku", "inline", "external", "reply", "short", 1, False],
        {"parts": ["reply", "short", "spec"]},
        [run(81472, 0, 48.4, "fail", "f-strings: expected ')' in call argument list"), run(83617, 0, 10.0, "pass")],
        "evolve/gen1/F/mcp_prompts.mojo", 16),
    ind(2, "probe", ["web-fetch", "inherited", "none", "none", "reply", "none", 0, False],
        {"text": "Do not fetch anything. Reply with exactly: ok"}, [run(4477, 0, 3.4, "n/a")], None, None,
        "fixed-cost probe of a lean agent"),
    ind(2, "G", ["web-fetch", "inherited", "inline", "external", "reply", "short", 1, True],
        {"parts": ["lean_rules", "reply", "short", "spec"]},
        [run(11063, 0, 21.2, "fail", "len() on a String"), run(12063, 0, None, "pass", estimated=True)],
        "evolve/gen2/G/mcp_prompts.mojo", 16),
]


def kpis(i):
    out = {}
    tokens = sum(r["agent_tokens"] for r in i["runs"])
    out["agent_tokens"] = tokens
    out["tool_calls"] = sum(r["tool_calls"] for r in i["runs"])
    out["repair_rounds"] = len(i["runs"]) - 1
    out["first_try_build"] = i["runs"][0]["build"] == "pass"
    if not i["candidate"]:
        return out
    text = open(os.path.join(REPO, i["candidate"]), encoding="utf-8").read()
    code = pure(text)
    out.update(code_lines=len(code), code_tokens=tok(code), passed=i["cases_passed"], total=16,
               quality_pass=i["cases_passed"] == 16,
               length_vs_rust=round(tok(code) / tok(RUST_CODE), 3),
               efficiency_rust_ported_pct=round(100 * tok(RUST_CODE) / tokens, 3),
               code_share_pct=round(100 * tok(code) / tokens, 3),
               first_answer_efficiency_pct=round(100 * tok(RUST_CODE) / i["runs"][0]["agent_tokens"], 3))
    i["output"] = dict(code=text, sha256=hashlib.sha256(text.encode()).hexdigest())
    return out


# What each harness alias ran on 2026-11-26. The orchestrating session ran Claude Opus 5.5, which
# a general-purpose subagent inherits; the Agent tool's "sonnet" and "haiku" are the current
# generation. web-fetch's definition names no model, so it inherited the session's.
ALIASES = {
    "opus": ("claude-opus-5-5", "Claude Opus 5.5"),
    "inherited": ("claude-opus-5-5", "Claude Opus 5.5"),
    "sonnet": ("claude-sonnet-5-5", "Claude Sonnet 5.5"),
    "haiku": ("claude-haiku-5-5", "Claude Haiku 5.5"),
}
# USD per million tokens (input, output), Anthropic list prices as OpenRouter lists them.
PRICES = {"claude-opus-5-5": (4.0, 20.0), "claude-sonnet-5-5": (2.0, 10.0), "claude-haiku-5-5": (0.1, 0.5)}


def units_of(i):
    """The units an individual ported, as sorted names (gens 0-2 ported mcp_prompts only)."""
    if i.get("results"):
        return sorted(i["results"])
    u = i.get("unit") or "mcp_prompts"
    names = u if isinstance(u, list) else u.split("+")
    return sorted(os.path.basename(n).removesuffix(".rs") for n in names)


def model_record(i):
    """Which model ran this individual, how it was reached, and how sure the record is."""
    g = i["genome"]
    agent, name = g.get("agent"), g.get("model")
    if agent in ("openrouter", "local"):
        served = [r.get("usage", {}).get("model") for r in i["runs"]]
        providers = sorted({r.get("usage", {}).get("provider") for r in i["runs"]} - {None})
        mid = name.split("/", 1)[-1].replace(".", "-") if agent == "openrouter" else name
        return dict(id=mid, requested=name, served=sorted(set(s for s in served if s)), backend=agent,
                    provider=providers or (["local GPU (RTX 5060 Ti)"] if agent == "local" else []),
                    effort=g.get("effort"), source="API response", confident=True)
    mid, display = ALIASES.get(name, (None, None))
    return dict(id=mid, display=display, requested=name, backend="claude-code-subagent", harness_agent=agent,
                effort=g.get("effort", "harness default"), source="harness alias, resolved by collect.py",
                confident=mid is not None and agent != "web-fetch")


def models_table(inds):
    out = {}
    for i in inds:
        m = i["model"]
        k = m["id"] or ("unknown:" + str(m["requested"]))
        e = out.setdefault(k, dict(id=m["id"], backends=[], individuals=[], price_usd_per_mtok=PRICES.get(m["id"])))
        if m["backend"] not in e["backends"]:
            e["backends"].append(m["backend"])
        e["individuals"].append(f"{i['generation']}:{i['id']}")
    return out


def main():
    inds = INDIVIDUALS[:]
    for extra in sorted(glob.glob(os.path.join(EV, "gen*", "run.json"))):
        inds += json.load(open(extra, encoding="utf-8"))["individuals"]
    for i in inds:
        i["kpis"] = kpis(i) if "kpis" not in i else i["kpis"]
        i["model"] = model_record(i)
        k = i["kpis"]
        # API runs before the fix took first_try_build from the results after repair: unknown.
        if i["model"]["backend"] in ("openrouter", "local") and k.get("repair_rounds") and not k.get("first_try_recorded"):
            k["first_try_build"] = None
        p = PRICES.get(i["model"]["id"])
        if "usage" in k and p:
            u = k["usage"]
            k["cost_usd_list"] = round((u.get("prompt", 0) * p[0] + u.get("completion", 0) * p[1]) / 1e6, 5)
        # Cost KPI: what the individual cost to produce, with how that figure was reached.
        if i["model"]["backend"] == "local":
            k["cost_usd"], k["cost_basis"] = 0.0, "local GPU: no API charge (electricity not counted)"
        elif "usage" in k and k["usage"].get("cost_usd") is not None:
            k["cost_usd"], k["cost_basis"] = round(k["usage"]["cost_usd"], 6), "billed: OpenRouter usage.cost"
        elif p:
            # A harness run reports one token total; pricing it all as input gives a floor.
            k["cost_usd"] = round(k["agent_tokens"] * p[0] / 1e6, 5)
            k["cost_basis"] = "estimate, lower bound: all agent tokens at the input list price (harness reports one total)"
        else:
            k["cost_usd"], k["cost_basis"] = None, "unknown model price"
        # Gen 3's harness runs recorded efficiency but not their units' Rust tokens; recover them from it.
        rust = k.get("rust_tokens") or (round(k["efficiency_rust_ported_pct"] * k["agent_tokens"] / 100)
                                        if k.get("efficiency_rust_ported_pct") else tok(RUST_CODE))
        k.setdefault("rust_tokens", rust)
        # Source tokens of every language; runs before gen 6 ported Rust only.
        k.setdefault("source_tokens", k["rust_tokens"])
        if k.get("efficiency_rust_ported_pct") is not None:
            k.setdefault("efficiency_source_ported_pct", k["efficiency_rust_ported_pct"])
        res = list((i.get("results") or {}).values())
        k.setdefault("by_lang", {"rust": dict(
            source_tokens=k["rust_tokens"],
            passed=k.get("passed", sum(r.get("passed") or 0 for r in res) if res else i.get("cases_passed")),
            total=k.get("total", sum(r.get("total") or 0 for r in res) if res else None),
            quality_pass=k.get("quality_pass"))})
        i["langs"] = "+".join(sorted(k["by_lang"]))
        if k["cost_usd"] is not None and k.get("quality_pass"):
            k["usd_per_1k_rust_tokens"] = round(1000 * k["cost_usd"] / rust, 6)
            k["usd_per_1k_source_tokens"] = round(1000 * k["cost_usd"] / k["source_tokens"], 6)
    # Fronts are computed within one unit set: efficiency depends on which units a run ported.
    for i in inds:
        i["kpis"]["pareto_group"] = i["langs"] + ": " + ",".join(units_of(i))
    alive = [i for i in inds if i["kpis"].get("quality_pass")]
    same = lambda a, b: a["kpis"]["pareto_group"] == b["kpis"]["pareto_group"]
    for i in alive:
        e, l = i["kpis"]["efficiency_rust_ported_pct"], i["kpis"]["length_vs_rust"]
        i["kpis"]["pareto"] = not any(
            j is not i and same(i, j) and j["kpis"]["efficiency_rust_ported_pct"] >= e and j["kpis"]["length_vs_rust"] <= l
            and (j["kpis"]["efficiency_rust_ported_pct"] > e or j["kpis"]["length_vs_rust"] < l) for j in alive)
    # The same front with cost per source token as a third objective (lower is better).
    priced = [i for i in alive if i["kpis"].get("usd_per_1k_source_tokens") is not None]
    obj = lambda i: (-i["kpis"]["efficiency_rust_ported_pct"], i["kpis"]["length_vs_rust"], i["kpis"]["usd_per_1k_source_tokens"])
    for i in priced:
        a = obj(i)
        i["kpis"]["pareto_with_cost"] = not any(
            j is not i and same(i, j) and all(x <= y for x, y in zip(obj(j), a)) and obj(j) != a for j in priced)
    doc = {
        "schema": "mojo-anything/evolve-runs@1",
        "goal": "the subagent brief that ports Rust to Mojo with the most code per token, the shortest code and the highest quality (issue ModelTok/mojo-anything#11)",
        "settings": {
            "unit": "src/mcp_prompts.rs",
            "rust_code_lines": len(RUST_CODE), "rust_code_tokens": tok(RUST_CODE),
            "judge": "evolve/eval.py: mojo build --Werror, 16 cases vs the Phase 1 binary's MCP answers",
            "cases_file": "evolve/cases_mcp_prompts.jsonl",
            "token_estimate": "pure-code tokens = characters / 3.5 (no tokenizer installed)",
            "pure_code": "blank lines, # and // comments and docstrings removed",
            "fitness": {"filter": "builds and passes every case",
                        "maximise": "efficiency_rust_ported_pct = Rust code tokens / agent tokens",
                        "minimise": "length_vs_rust = output code tokens / Rust code tokens",
                        "cost": "cost_usd (see cost_basis) and usd_per_1k_rust_tokens = cost per 1,000 Rust code tokens ported, minimised in pareto_with_cost"},
            "genes": {"agent": ["general-purpose", "web-fetch", "mojo-porter"], "model": ["opus", "sonnet", "haiku"],
                      "context": ["read", "inline"], "verify": ["self", "external"], "channel": ["write", "reply"],
                      "style": ["terse", "short"], "batch": "units per agent", "rules_in_brief": [False, True],
                      "backend": ["claude-code-subagent", "openrouter", "local"],
                      "effort": ["none", "low", "medium", "high", None], "repair": "rounds sending each failing unit back with its error",
                      "temperature": "0-2, not offered for Claude 5.5", "top_p": "0-1", "top_k": "int", "min_p": "0-1",
                      "seed": "int, not offered for Claude 5.5", "frequency_penalty": "float", "presence_penalty": "float",
                      "repetition_penalty": "float", "verbosity": ["low", "medium", "high"], "stop": "stop sequences",
                      "max_tokens": "output cap per call", "structured": "files returned as a JSON object (structured outputs)",
                      "max_price": "[in, out] USD per million tokens a provider may charge", "sort": ["price", "throughput", "latency"],
                      "budget_usd": "a run stops calling once it has cost this much",
                      "settings_sent / settings_ignored": "what the model accepted, from OpenRouter's supported_parameters"},
            "mojo": "1.2.0", "date": "2026-11-26",
        },
        "brief_parts": dict(PREFIX, pointers=BRIEF_POINTERS, spec="the Rust source of src/mcp_prompts.rs, the target signatures and the helper signatures (parse_json/Value, write_string, skill_file_text)"),
        "models": models_table(inds),
        "individuals": inds,
        "generations": {str(g): {"best": max((i for i in alive if i["generation"] == g),
                                             key=lambda i: i["kpis"]["efficiency_rust_ported_pct"], default={"id": None})["id"]}
                        for g in sorted({i["generation"] for i in inds})},
    }
    json.dump(doc, open(os.path.join(EV, "runs.json"), "w", encoding="utf-8", newline="\n"), indent=2, ensure_ascii=False)
    for i in inds:
        k = i["kpis"]
        print(i["generation"], i["id"], k.get("agent_tokens"), k.get("efficiency_rust_ported_pct"), k.get("length_vs_rust"), k.get("pareto", ""))


main()
