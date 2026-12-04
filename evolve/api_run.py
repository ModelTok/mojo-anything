#!/usr/bin/env python3
"""Run one brief genome through the Claude Messages API directly, judge it, and record it.

No agent harness (OpenRouter chat completions): the request holds only the system prompt below and the brief, so no
CLAUDE.md, memory, tool schemas or skill lists reach the model. Token counts are the API's own
`usage` (input, cache writes, cache reads, output including thinking), not estimates.

Usage: evolve/api_run.py <gen> <id> --units mcp_prompts,codegen_py,codegen_batch
           [--model claude-sonnet-5-5] [--effort low] [--mode batch|single] [--dry-run]
--dry-run counts the prompt's tokens with the free count_tokens endpoint and sends nothing.
Writes evolve/gen<gen>/<id>/<unit>.mojo and appends the individual to evolve/gen<gen>/run.json.
"""
import argparse, hashlib, json, os, re, subprocess, sys, time, urllib.error, urllib.request

ENDPOINT = "https://openrouter.ai/api/v1/chat/completions"


def api_key():
    key = os.environ.get("OPENROUTER_API_KEY")
    path = os.path.expanduser("~/.config/openrouter/key")
    if not key and os.path.exists(path):
        key = open(path).read().strip()
    if not key:
        sys.exit("no OpenRouter key: set OPENROUTER_API_KEY or write it to ~/.config/openrouter/key")
    return key


MODELS_URL = "https://openrouter.ai/api/v1/models"
# Sampling and output settings, each a gene. None means "not sent": the provider's default applies.
SAMPLING = ("temperature", "top_p", "top_k", "min_p", "seed", "frequency_penalty", "presence_penalty",
            "repetition_penalty", "verbosity", "stop")
OLLAMA_OPTIONS = ("temperature", "top_p", "top_k", "min_p", "seed", "frequency_penalty", "presence_penalty",
                  "repetition_penalty", "stop")


def model_info(model):
    """The model's entry in OpenRouter's public list (no key needed), cached for a day."""
    path = os.path.join(EV, "openrouter_models.json")
    if not os.path.exists(path) or time.time() - os.path.getmtime(path) > 86400:
        with urllib.request.urlopen(MODELS_URL, timeout=60) as r:
            open(path, "wb").write(r.read())
    return next((m for m in json.load(open(path))["data"] if m["id"] == model), None)


def files_schema(names):
    """A JSON schema asking for one string per file, so a reply cannot lose its file markers."""
    return {"name": "mojo_files", "strict": True,
            "schema": {"type": "object", "additionalProperties": False, "required": list(names),
                       "properties": {n: {"type": "string", "description": f"the whole of {n}.mojo"} for n in names}}}


def settings_for(model, s, local):
    """Split the requested settings into those this model accepts and those it would ignore."""
    wanted = {k: s[k] for k in SAMPLING if s.get(k) is not None}
    if s.get("structured"):
        wanted["structured_outputs"] = True
    if local:
        allowed = set(OLLAMA_OPTIONS) | {"structured_outputs"}
    else:
        info = model_info(model)
        if info is None:
            sys.exit(f"{model} is not in OpenRouter's model list")
        allowed = set(info.get("supported_parameters", []))
    sent = {k: v for k, v in wanted.items() if k in allowed}
    return sent, sorted(set(wanted) - set(sent))


def call(model, effort, brief, local=None, s=None, names=(), system=None):
    """One chat completion, on OpenRouter or (local = base URL) on a local Ollama server on the
    GPU; returns (text, usage dict, finish reason). `s` holds the sampling and output genes."""
    s = s or {}
    system = system or SYSTEM
    sent, _ = settings_for(model, s, local)
    structured = sent.pop("structured_outputs", False) and names
    if local:
        # Ollama's native API: its OpenAI route cannot raise the 4096-token default context, and a
        # thinking model spent the whole window thinking (content empty, finish "length").
        options = dict(num_ctx=32768, num_predict=s.get("max_tokens") or 16000, **sent)
        body = dict(model=model, stream=False, think=effort != "none", options=options,
                    messages=[{"role": "system", "content": system}, {"role": "user", "content": brief}])
        if structured:
            body["format"] = files_schema(names)["schema"]
        url, headers = local.rstrip("/") + "/api/chat", {"Content-Type": "application/json"}
    else:
        body = dict(model=model, max_tokens=s.get("max_tokens") or 32000, usage={"include": True},
                    messages=[{"role": "system", "content": [{"type": "text", "text": system, "cache_control": {"type": "ephemeral"}}]},
                              {"role": "user", "content": brief}], **sent)
        if effort:
            body["reasoning"] = {"effort": effort}
        if structured:
            body["response_format"] = {"type": "json_schema", "json_schema": files_schema(names)}
        provider = {}
        if s.get("max_price") is not None:
            # USD per million tokens; OpenRouter refuses providers above it instead of charging more.
            provider["max_price"] = {"prompt": s["max_price"][0], "completion": s["max_price"][1]}
        if s.get("sort"):
            provider["sort"] = s["sort"]
        if structured:
            provider["require_parameters"] = True
        if provider:
            body["provider"] = provider
        url, headers = ENDPOINT, {"Authorization": "Bearer " + api_key(), "Content-Type": "application/json",
                                  "X-Title": "evolve-brief"}
    win_curl = "/mnt/c/Windows/System32/curl.exe"
    if local and "localhost" in local and os.path.exists(win_curl):
        # A server on Windows' own localhost (Ollama's default) is not reachable from WSL's NAT;
        # Windows' curl runs on the Windows side and reaches it without exposing the port.
        done = subprocess.run([win_curl, "-s", "-m", "1800", "-H", "Content-Type: application/json",
                               "--data-binary", "@-", url], input=json.dumps(body).encode(), capture_output=True)
        if done.returncode != 0:
            sys.exit(f"local server: curl exit {done.returncode}: {done.stderr.decode()[:300]}")
        resp = json.loads(done.stdout)
    else:
        req = urllib.request.Request(url, data=json.dumps(body).encode(), method="POST", headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=1800) as r:
                resp = json.load(r)
        except urllib.error.HTTPError as e:
            sys.exit(f"{url} {e.code}: {e.read().decode()[:500]}")
    if "error" in resp:
        sys.exit(f"{url} error: {json.dumps(resp['error'])[:500]}")
    if local:
        m = resp["message"]
        thinking = m.get("thinking") or ""
        usage = dict(prompt=resp.get("prompt_eval_count", 0), completion=resp.get("eval_count", 0), cached=0,
                     cache_write=0, reasoning=round(len(thinking) / 3.5), cost_usd=0, provider="ollama (local GPU)",
                     model=resp.get("model"))
        return m.get("content") or "", usage, resp.get("done_reason")
    choice = resp["choices"][0]
    u = resp.get("usage", {})
    usage = dict(prompt=u.get("prompt_tokens", 0), completion=u.get("completion_tokens", 0),
                 cached=(u.get("prompt_tokens_details") or {}).get("cached_tokens", 0),
                 cache_write=(u.get("prompt_tokens_details") or {}).get("cache_write_tokens", 0),
                 reasoning=(u.get("completion_tokens_details") or {}).get("reasoning_tokens", 0),
                 cost_usd=u.get("cost"), provider=resp.get("provider"), model=resp.get("model"))
    return choice["message"].get("content") or "", usage, choice.get("finish_reason")

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EV = os.path.join(REPO, "evolve")
UNITS = json.load(open(os.path.join(EV, "units.json")))

# Stable first, so the prefix caches across calls.
SYSTEM = """You translate code to Mojo 1.2. Reply with the code only: no prose, no markdown fence, no comments, no docstrings, and no note after the code.

Mojo 1.2 rules:
- Functions are `def`; type aliases are `comptime`. No f-strings: build text with `+`.
- No `len()` on a `String`: use `s.byte_length()`. `String(s[byte=a:b])` slices bytes; `s.find(x)` is -1 when absent; `String(s.strip())`.
- A `List` is not implicitly copyable: use `.copy()` or move with `^`; build lists with `append`.
- `--Werror` rejects a variable assigned and then overwritten before use: declare `var x: String`.
- `raise Error("...")` for errors; bind an error before raising a call result (`var e = f(); raise e^`).

Fewest lines: one literal over concatenation, no helper used once, parse inputs once."""

MARK = "#### FILE "

# The shortness gene (--short): explicit rules aimed at the port's token count.
SHORT = """Shortest code wins, as long as every case still matches:
- Let Mojo infer local types (`var x = ...`); annotate only parameters, results and fields.
- No blank lines inside a function, no type the compiler does not need, no helper called once.
- `return a if c else b` over an if/else that only returns; `x += 1` over `x = x + 1`.
- `@fieldwise_init` instead of an `__init__` that only copies its arguments into fields."""


LANG_NAME = {"rust": "Rust", "cpp": "C++"}
PACK_FOR = {"rust": "from-rust.md", "cpp": "from-cpp.md"}
KNOWLEDGE = os.path.join(EV, "knowledge")


def source_code(u):
    if "source_text" in u:   # a renamed view (--rename): comments are already gone
        return u["source_text"]
    text = open(os.path.join(REPO, u["source"])).read()
    if u["lines"]:
        a, b = u["lines"]
        text = "\n".join(text.splitlines()[a - 1:b])
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    keep = [l for l in text.splitlines() if l.strip() and not l.strip().startswith("//")]
    return "\n".join(keep)


# The rename gene (--rename, owner 2026-11-27): a C++ unit is shown under an alias file name with
# every name it declares replaced by a placeholder (evolve/rename/<unit>.json, made by
# rename_units.py), so the model takes no meaning from identifiers. Its reply is mapped back to the
# real names before the judge sees it. Units without a rename file (Rust) are shown as they are.
RENAME = {}   # real unit name -> dict(alias, map {placeholder: real}, view)
# A real internal name that is a Mojo keyword or builtin gets a `_` when mapped back.
MOJO_RESERVED = set("""def fn struct trait var let alias comptime if elif else for while in return raise raises try
except finally with as pass break continue and or not is True False None import from owned borrowed inout mut out ref
deinit self Self read String Int Float64 Float32 Int64 Int32 Int8 UInt8 UInt64 Bool List Dict Optional Tuple SIMD
DType len min max abs print str range round pow Error""".split())
WORD = re.compile(r"\b[A-Za-z_]\w*\b")


def load_rename(units):
    for k, n in enumerate(units, 1):
        path = os.path.join(EV, "rename", f"{n}.json")
        if UNITS[n]["lang"] != "cpp" or not os.path.exists(path):
            continue
        r = json.load(open(path, encoding="utf-8"))
        view = dict(UNITS[n], source_text=r["source"], exports=r["exports"], notes=r["notes"])
        exported = set(WORD.findall(UNITS[n]["exports"]))
        back = {p: (real if real in exported or real not in MOJO_RESERVED else real + "_") for p, real in r["map"].items()}
        RENAME[n] = dict(alias=f"u{k}", map=back, fwd={real: p for p, real in r["map"].items()}, view=view)


def shown(n):
    return RENAME[n]["alias"] if n in RENAME else n


def view(n):
    return RENAME[n]["view"] if n in RENAME else UNITS[n]


def to_real(n, code):
    """The model's code with placeholders put back to the unit's real names."""
    if n not in RENAME:
        return code
    m = RENAME[n]["map"]
    return WORD.sub(lambda w: m.get(w.group(0), w.group(0)), code)


def to_shown(n, text):
    """Judge output (real names) in the placeholders the model saw. One- and two-letter names are
    left alone, so English words in an error message are not rewritten."""
    if n not in RENAME:
        return text
    f = dict(RENAME[n]["fwd"], **{n: RENAME[n]["alias"]})
    return WORD.sub(lambda w: f[w.group(0)] if w.group(0) in f and len(w.group(0)) > 2 else w.group(0), text)


def unit_block(name, u):
    parts = [f"Exports:\n{u['exports']}"]
    if u["imports"]:
        parts.append(f"You can import:\n{u['imports']}")
    if u["notes"]:
        parts.append(u["notes"])
    parts.append(f"{LANG_NAME[u['lang']]}:\n{source_code(u)}")
    return "\n\n".join(parts)


# --pack-lang-file LANG=PATH: a language pack read from PATH instead of knowledge/from-<lang>.md
# (GEPA candidates, later pack versions). The pack's name in the record is the file's name.
PACK_FILE = {}


def packs_for(lang, core, lang_pack):
    """The knowledge packs a call in this language carries, as (name, text)."""
    out = [("mojo-core.md", os.path.join(KNOWLEDGE, "mojo-core.md"))] if core else []
    if lang_pack:
        path = PACK_FILE.get(lang) or os.path.join(KNOWLEDGE, PACK_FOR[lang])
        out.append((os.path.basename(path), path))
    return [(n, open(p, encoding="utf-8").read().strip()) for n, p in out]


def system_for(lang, core, lang_pack):
    return "\n\n".join([SYSTEM] + [t for _, t in packs_for(lang, core, lang_pack)])


def briefs(units, mode, structured=False, batch_size=0):
    """Groups of units, one call each, never mixing languages, at most batch_size units each (0: no
    limit); returns (groups, texts)."""
    if mode == "single" or (structured and len(units) == 1):
        return [[n] for n in units], [f"Port this {LANG_NAME[UNITS[n]['lang']]} to one Mojo file, `mojo_anything/{shown(n)}.mojo`.\n\n"
                                      + unit_block(shown(n), view(n)) for n in units]
    groups, texts = [], []
    by_lang = [[n for n in units if UNITS[n]["lang"] == lang] for lang in dict.fromkeys(UNITS[n]["lang"] for n in units)]
    step = batch_size or max(len(u) for u in by_lang)
    for g in (lu[i:i + step] for lu in by_lang for i in range(0, len(lu), step)):
        lang = UNITS[g[0]]["lang"]
        if len(g) == 1:
            groups.append(g)
            texts.append(f"Port this {LANG_NAME[lang]} to one Mojo file, `mojo_anything/{shown(g[0])}.mojo`.\n\n" + unit_block(shown(g[0]), view(g[0])))
        else:
            groups.append(g)
            texts.append(group_brief(g, lang, structured))
    return groups, texts


def group_brief(units, lang, structured):
    head = (f"Port these {len(units)} {LANG_NAME[lang]} modules to {len(units)} Mojo files. " +
            ("Reply with a JSON object whose keys are the unit names and whose values are the whole files."
             if structured else f"Reply with each file preceded by its own marker line, exactly `{MARK}<name>.mojo`, and nothing else."))
    body = "\n\n".join(f"#### UNIT {i}: {shown(n)}.mojo\n\n" + unit_block(shown(n), view(n)) for i, n in enumerate(units, 1))
    return head + "\n\n" + body


def split_files(text, names, structured=False):
    if structured:
        try:
            got = json.loads(text)
        except json.JSONDecodeError:
            return {}
        return {k.removesuffix(".mojo"): v for k, v in got.items() if isinstance(v, str)}
    if len(names) == 1 and MARK not in text:
        return {names[0]: text}
    out = {}
    for chunk in text.split(MARK)[1:]:
        head, _, body = chunk.partition("\n")
        out[head.strip().removesuffix(".mojo")] = body
    return out


def clean(code):
    code = re.sub(r"^```[a-z]*\n|```\s*$", "", code.strip(), flags=re.M)
    return code.strip() + "\n"


def failure_text(r):
    """What a repair prompt shows: the crash first, then the build error, then the failing cases."""
    parts = [r[k] for k in ("run_error", "build_error") if r.get(k)]
    if r.get("fails"):
        parts.append(json.dumps(r["fails"], ensure_ascii=False))
    return "\n".join(parts)[:2000] or "no detail from the judge"


def judge(unit, path, tokens):
    cmd = ["python3"] + [os.path.join(REPO, UNITS[unit]["judge"][0])] + UNITS[unit]["judge"][1:] + [path, str(tokens)]
    out = subprocess.run(cmd, capture_output=True, text=True, cwd=REPO).stdout.strip().splitlines()
    return json.loads(out[-1]) if out else {"compiles": False, "build_error": "judge printed nothing"}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("gen", type=int)
    ap.add_argument("id")
    ap.add_argument("--units", default="mcp_prompts,codegen_py,codegen_batch,levenshtein,Triangle,parse_positive")
    ap.add_argument("--model", default="anthropic/claude-sonnet-5.5")
    ap.add_argument("--effort", default="low", help="reasoning effort (none, low, medium, high); 'default' sends none")
    ap.add_argument("--mode", default="batch", choices=["batch", "single"])
    ap.add_argument("--cap-scale", type=float, default=0,
                    help="output cap per call = this x the source tokens of the call's units + --cap-extra (0: --max-tokens)")
    ap.add_argument("--cap-extra", type=int, default=64)
    ap.add_argument("--batch-size", type=int, default=0, help="batch mode: at most this many units per call (0: one call per language)")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--rename", action="store_true", help="show C++ units with placeholder names (evolve/rename/) and map the reply back")
    ap.add_argument("--repair", type=int, default=0, help="rounds that send each failing unit back with its error")
    ap.add_argument("--local", help="base URL of a local OpenAI-compatible server (Ollama: http://localhost:11434)")
    for k in ("temperature", "top_p", "min_p", "frequency_penalty", "presence_penalty", "repetition_penalty"):
        ap.add_argument("--" + k.replace("_", "-"), type=float)
    ap.add_argument("--top-k", type=int)
    ap.add_argument("--seed", type=int)
    ap.add_argument("--verbosity", choices=["low", "medium", "high"])
    ap.add_argument("--stop", action="append", help="a stop sequence (repeatable)")
    ap.add_argument("--max-tokens", type=int, help="output cap per call (default 32000 OpenRouter, 16000 local)")
    ap.add_argument("--structured", action="store_true", help="ask for the files as a JSON object (structured outputs)")
    ap.add_argument("--max-price", type=float, nargs=2, metavar=("IN", "OUT"), help="USD per million tokens a provider may charge")
    ap.add_argument("--sort", choices=["price", "throughput", "latency"], help="OpenRouter provider order")
    ap.add_argument("--pack-core", action="store_true", help="add knowledge/mojo-core.md (Mojo 1.2 facts) to the system prompt")
    ap.add_argument("--pack-lang", action="store_true", help="add the source language's pack (knowledge/from-<lang>.md)")
    ap.add_argument("--teach", action="store_true", help="both packs (--pack-core --pack-lang)")
    ap.add_argument("--no-rules", action="store_true", help="system prompt without the Mojo rules: tests what the model knows")
    ap.add_argument("--budget-usd", type=float, default=0.25, help="stop calling once this run has cost this much")
    ap.add_argument("--short", action="store_true", help="add the shortness rules (SHORT) to the system prompt")
    ap.add_argument("--pack-lang-file", action="append", default=[], metavar="LANG=PATH",
                    help="read LANG's language pack from PATH (relative to the repo) instead of knowledge/; repeatable")
    ap.add_argument("--run-dir", help="write the run here (relative to the repo) instead of evolve/gen<gen>/, "
                    "so experiments stay out of the generations collect.py reads")
    o = ap.parse_args()
    if o.pack_lang_file and not (o.pack_lang or o.teach):
        sys.exit("--pack-lang-file replaces a language pack, so it needs --pack-lang (or --teach)")
    for spec in o.pack_lang_file:
        lang, _, path = spec.partition("=")
        if lang not in PACK_FOR or not path:
            sys.exit(f"--pack-lang-file wants LANG=PATH with LANG one of {sorted(PACK_FOR)}, got {spec!r}")
        PACK_FILE[lang] = os.path.join(REPO, path)
        if not os.path.exists(PACK_FILE[lang]):
            sys.exit(f"no pack file at {PACK_FILE[lang]}")
    run_dir = os.path.join(REPO, o.run_dir) if o.run_dir else os.path.join(EV, f"gen{o.gen}")
    global SYSTEM
    if o.no_rules:
        SYSTEM = SYSTEM.split("\n\nMojo 1.2 rules:")[0]
    if o.short:
        SYSTEM = SYSTEM + "\n\n" + SHORT
    if o.teach:
        o.pack_core = o.pack_lang = True
    if o.effort == "default":
        o.effort = None
    units = o.units.split(",")
    s = {k: getattr(o, k) for k in SAMPLING + ("max_tokens", "structured", "max_price", "sort")}
    sent, ignored = settings_for(o.model, s, o.local)
    if o.rename:
        load_rename(units)
    groups, texts = briefs(units, o.mode, o.structured, o.batch_size)
    src_tok = {n: round(len(source_code(UNITS[n]) + "\n") / 3.5) for n in units}
    # The owner's rule (2026-11-27): a call may output about as much as the code it ports (2x the
    # source tokens plus 64 for the reply's fences and file names), so reasoning and prose crowd
    # out the code instead of padding it.
    cap = lambda names: round(o.cap_scale * sum(src_tok[n] for n in names) + o.cap_extra) if o.cap_scale else o.max_tokens
    if o.dry_run:
        for g, t in zip(groups, texts):
            lang = UNITS[g[0]]["lang"]
            sysp = system_for(lang, o.pack_core, o.pack_lang)
            print(f"group {lang} [{','.join(g)}] packs={[n for n, _ in packs_for(lang, o.pack_core, o.pack_lang)]} "
                  f"system={round(len(sysp) / 3.5)} total={round(len(sysp + t) / 3.5)} input tokens (estimate; nothing sent) "
                  f"output cap={cap(g)}")
        print("settings sent:", json.dumps(sent), "| ignored by this model:", ignored)
        return
    usage_all = []
    spent = lambda: sum((x.get("cost_usd") or 0) for x in usage_all)
    stopped = None
    outdir = os.path.join(run_dir, o.id)
    os.makedirs(outdir, exist_ok=True)
    runs, files, seen = [], {}, {}
    for g, t in zip(groups, texts):
        if spent() >= o.budget_usd:
            stopped = f"budget {o.budget_usd} USD reached after {spent():.4f}"
            break
        start = time.time()
        lang = UNITS[g[0]]["lang"]
        text, usage, finish = call(o.model, o.effort, t, o.local, dict(s, max_tokens=cap(g)), g, system_for(lang, o.pack_core, o.pack_lang))
        total = usage["prompt"] + usage["completion"]
        usage_all.append(usage)
        open(os.path.join(outdir, f"reply-{len(runs) + 1}.txt"), "w").write(text)
        real = {shown(n): n for n in g}
        for name, code in split_files(text, [shown(n) for n in g], o.structured).items():
            if name in real:
                seen[real[name]] = clean(code)   # as the model wrote it, for repair prompts
                files[real[name]] = to_real(real[name], seen[real[name]])
        runs.append(dict(agent_tokens=total, tool_calls=0, seconds=round(time.time() - start, 1),
                         build="pending", stop_reason=finish, usage=usage, units=g, lang=lang))
    tokens = sum(r["agent_tokens"] for r in runs)
    results = {}
    for name in units:
        path = os.path.join(outdir, f"{name}.mojo")
        if name not in files:
            results[name] = {"compiles": False, "build_error": "missing from the reply"}
            continue
        open(path, "w").write(files[name])
        results[name] = judge(name, path, tokens)
    first_build = {n: bool(results[n].get("compiles")) for n in units}   # before any repair
    rounds = 0
    for _ in range(o.repair):
        # A unit missing from the reply (cut off by the output cap, or skipped) is repaired too: it
        # goes alone in a fresh call. Until 2026-11-27 only units with a file were retried.
        failing = [n for n in units if not (results[n].get("compiles") and results[n].get("passed") == results[n].get("total"))]
        if not failing:
            break
        rounds += 1
        done = []
        for n in failing:
            if spent() >= o.budget_usd:
                stopped = f"budget {o.budget_usd} USD reached after {spent():.4f}"
                break
            r = results[n]
            a = shown(n)
            reply = "Reply with a JSON object whose one key, " + a + ", holds the whole file." if o.structured else "Reply with the whole file only."
            if n not in files:
                fix = (f"Your earlier reply did not include `mojo_anything/{a}.mojo` (it was cut off or left out). "
                       f"Port this {LANG_NAME[UNITS[n]['lang']]} to that one Mojo file.\n\n{unit_block(a, view(n))}\n\n{reply}")
            else:
                why = to_shown(n, failure_text(r))
                fix = (f"This Mojo file, `mojo_anything/{a}.mojo`, is wrong.\n\n{seen[n]}\n\n"
                       f"{'Build error' if not r.get('compiles') else 'Failing cases'}:\n{why[-2000:]}\n\n"
                       f"It ports this spec:\n\n{unit_block(a, view(n))}\n\n" + reply.replace("whole file", "whole fixed file"))
            start = time.time()
            lang = UNITS[n]["lang"]
            text, usage, finish = call(o.model, o.effort, fix, o.local, dict(s, max_tokens=cap([n])), [n], system_for(lang, o.pack_core, o.pack_lang))
            usage_all.append(usage)
            runs.append(dict(agent_tokens=usage["prompt"] + usage["completion"], tool_calls=0,
                             seconds=round(time.time() - start, 1), build="pending", stop_reason=finish,
                             usage=usage, units=[n], repair_round=rounds, lang=lang))
            got = split_files(text, [a], o.structured)
            seen[n] = clean(got.get(a, "" if o.structured else text))
            files[n] = to_real(n, seen[n])
            open(os.path.join(outdir, f"{n}.mojo"), "w").write(files[n])
            done.append(n)
        tokens = sum(x["agent_tokens"] for x in runs)
        for n in done:
            results[n] = judge(n, os.path.join(outdir, f"{n}.mojo"), tokens)
        if stopped:
            break
    ok =all(r.get("compiles") and r.get("passed") == r.get("total") for r in results.values())
    for r in runs:
        # The first call's build is the build before any repair; a repair call's is the final one.
        r["build"] = "pass" if all((results[n].get("compiles") if "repair_round" in r else first_build[n]) for n in r["units"]) else "fail"
    src_tok = {n: round(len(source_code(UNITS[n]) + "\n") / 3.5) for n in units}
    rust_tokens = sum(src_tok.values())   # all source languages; the key keeps its old name for the chart
    by_lang = {}
    for n in units:
        b = by_lang.setdefault(UNITS[n]["lang"], dict(units=[], source_tokens=0, passed=0, total=0))
        b["units"].append(n)
        b["source_tokens"] += src_tok[n]
        b["passed"] += results[n].get("passed") or 0
        b["total"] += results[n].get("total") or 0
    for b in by_lang.values():
        b["quality_pass"] = all(results[n].get("compiles") and results[n].get("passed") == results[n].get("total") for n in b["units"])
    used = sorted({lang for lang in by_lang})
    packs = [dict(name=n, sha256=hashlib.sha256(t.encode()).hexdigest()[:16])
             for n, t in dict(sum((packs_for(l, o.pack_core, o.pack_lang) for l in used), [])).items()]
    code_tokens = sum(results[n].get("code_tokens", 0) for n in units)
    ind = dict(generation=o.gen, id=o.id, unit="+".join(units),
               genome=dict(agent="local" if o.local else "openrouter", model=o.model, context="inline", verify="external", channel="reply",
                           style="short", batch=len(units) if o.mode == "batch" else 1, batch_size=(o.batch_size or None) if o.mode == "batch" else None, rules_in_brief=False, rules=not o.no_rules, short_rules=o.short, pack_core=o.pack_core, pack_lang=o.pack_lang, packs=packs,
                           effort=o.effort, repair=o.repair, max_tokens=o.max_tokens,
                           cap_scale=o.cap_scale or None, cap_extra=o.cap_extra if o.cap_scale else None, structured=o.structured,
                           rename=bool(RENAME) or None,
                           budget_usd=o.budget_usd, settings_sent=sent, settings_ignored=ignored,
                           provider=dict(max_price=o.max_price, sort=o.sort)),
               brief=dict(system={l: system_for(l, o.pack_core, o.pack_lang) for l in used}, user=texts), runs=runs,
               candidate=[os.path.relpath(os.path.join(outdir, f"{n}.mojo"), REPO) for n in units],
               cases_passed=sum(r.get("passed", 0) for r in results.values()), notes="Messages API, no harness",
               results=results, stopped=stopped,
               kpis=dict(agent_tokens=tokens, tool_calls=0, repair_rounds=rounds,
                         first_try_build=all(first_build.values()), first_try_recorded=True, quality_pass=ok,
                         code_tokens=code_tokens, rust_tokens=rust_tokens, source_tokens=rust_tokens, by_lang=by_lang,
                         length_vs_rust=round(code_tokens / rust_tokens, 3),
                         efficiency_rust_ported_pct=round(100 * rust_tokens / tokens, 3),
                         efficiency_source_ported_pct=round(100 * rust_tokens / tokens, 3),
                         usage={k: sum((x[k] or 0) for x in usage_all) for k in ("prompt", "completion", "cached", "cache_write", "reasoning", "cost_usd")}))
    # This run's own record first, so a reader never needs run.json (search.py reads this one).
    os.makedirs(outdir, exist_ok=True)
    tmp = os.path.join(outdir, "individual.json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(ind, f, indent=2, ensure_ascii=False)
    os.replace(tmp, os.path.join(outdir, "individual.json"))
    # Parallel runs share run.json: read, merge and replace it under an exclusive lock.
    import fcntl
    rp = os.path.join(run_dir, "run.json")
    with open(rp + ".lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        doc = json.load(open(rp, encoding="utf-8")) if os.path.exists(rp) else {"individuals": []}
        doc["individuals"] = [i for i in doc["individuals"] if i["id"] != o.id] + [ind]
        tmp = f"{rp}.{os.getpid()}.tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(doc, f, indent=2, ensure_ascii=False)
        os.replace(tmp, rp)
    print(json.dumps(dict(id=o.id, ok=ok, tokens=tokens, cost_usd=round(spent(), 5), stopped=stopped, usage=ind["kpis"]["usage"],
                          efficiency=ind["kpis"]["efficiency_rust_ported_pct"], length=ind["kpis"]["length_vs_rust"],
                          results={n: (r.get("passed"), r.get("total"), r.get("build_error", "")[:200]) for n, r in results.items()})))


if __name__ == "__main__":
    main()
