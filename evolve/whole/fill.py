"""Fill skeleton bodies with a model, then check the whole package compiles (pilot: compile rate).

Usage: python3 evolve/whole/fill.py --pick N [--seed S] [--model M] [--repair R] [--budget USD] [--run NAME]
       python3 evolve/whole/fill.py --ids F12,F99 ...

For each picked function: the prompt holds the Mojo rules, the declarations it needs from the
skeleton (its own struct, the structs its C++ names, the signatures of functions it calls) and
its C++ source; the reply is the one `def`. All replies go into a copy of the skeleton package,
`mojo package` checks it, and errors are mapped back to the function whose lines they fall in:
autofix.py's free rules repair what they can, the rest go back to their stub and, with --repair,
get their errors and another try. A body with one mechanical form (`new (this) X();`) comes from
`template`, and one that does nothing where the C++ does something is refused; --raw turns these off.
Writes evolve/whole/.build/fill/<run>/result.json.
"""
import concurrent.futures as cf, json, os, random, re, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, ".build")
EVOLVE = os.path.dirname(HERE)
REPO = os.path.dirname(EVOLVE)
EP = os.path.expanduser("~/github/EnergyPlus")
sys.path.insert(0, EVOLVE)
import api_run  # noqa: E402
import anon  # noqa: E402
import autofix  # noqa: E402
import store as store_mod  # noqa: E402

RULES_HEAD = open(os.path.join(HERE, "rules", "energyplus.md")).read().rstrip("\n")  # the project's own rules; --rules FILE for another
IDIOM_LIST = re.findall(r"^- .*(?:\n  .*)*", open(os.path.join(HERE, "idioms.md")).read(), re.M)
# --idioms picked: an idiom goes into the prompt of a function whose C++ shows its pattern (text in the idiom, pattern)
IDIOM_WHEN = [("Mutable untracked pointer", r"const\s*(?:override\s*)?\{[\s\S]*(?:&|->)"),
              ("A nullable C++ pointer", r"nullptr|\w\s*\*\s*\w+\s*[=;,)]"),
              ("An alias to an object", r"auto\s*(?:const\s*)?&|\w+\s*(?:const\s*)?&\s*\w+\s*[=({]"),
              ("An object inside state used", r"state\.data\w+->[^;]*\(\s*state"),
              ("Copy a List", r"std::vector|\bfor\s*\(|\.size\(\)"),
              ("Element types of ObjexxFCL", r"template\s*<"),
              ("`x = y` on an ObjexxFCL", r"Array\dD|\bOptional|\w+\s*=\s*[\w.>()-]+;"),
              ("Raise a value returned", r"\bthrow\b"),
              ("Float literals are folded", r"\d\.\d*|\d[eE][-+]?\d"),
              ("`min(a, b)` and", r"\b(?:min|max)\s*\(")]


def picked_idioms(cpp):
    when = [(t, p) for t, p in IDIOM_WHEN if re.search(p, cpp)]
    return [i for i in IDIOM_LIST if any(i[2:].startswith(t) for t, _ in when)]


IDIOMS = "current"
RULES = RULES_HEAD + "\n\n" + open(os.path.join(HERE, "idioms.md")).read()



def cpp_text(fn):
    b = fn.get("body")
    if not b:
        return None
    lines = open(os.path.join(EP, b["file"]), errors="replace").read().splitlines()
    return "\n".join(lines[b["start"] - 1:b["end"]])


def context(fn, cpp, idx, by_short):
    """Declarations the function needs: its struct, structs named in its C++ (fields used only), callees."""
    parts, seen = [], set()
    words = set(re.findall(r"\b\w+\b", cpp))
    if fn["owner"]:
        parts.append(idx["structs"][fn["owner"]])
        seen.add(fn["owner"])
    sig_types = set(re.findall(r"\b([A-Z]\w*__\w+|EnergyPlusData)\b", fn["decl"]))
    state_fields = set(re.findall(r"state\.(data\w+)", cpp))
    want = sig_types | {s for s in idx["structs"] if s.split("__")[-1] in words and len(s.split("__")[-1]) > 3}
    for s in sorted(want - seen):
        text = idx["structs"].get(s)
        if not text:
            continue
        lines = text.splitlines()
        if s == "EnergyPlusData":
            keep = [l for l in lines if any(f"var {f}:" in l for f in state_fields)]
            parts.append("struct EnergyPlusData:  # only the fields this function uses\n" + "\n".join(keep))
            for l in keep:
                m = re.search(r"OwnedPointer\[(\w+)\]", l)
                if m and m.group(1) not in want and m.group(1) in idx["structs"]:
                    body = idx["structs"][m.group(1)].splitlines()
                    fl = [x for x in body if re.match(r"\s+var (\w+):", x) and re.match(r"\s+var (\w+):", x).group(1) in words]
                    parts.append(f"struct {m.group(1)}:  # fields this function uses\n" + "\n".join(fl))
        elif len(lines) > 40:
            fl = [x for x in lines if re.match(r"\s+var (\w+):", x) and re.match(r"\s+var (\w+):", x).group(1) in words]
            ms = [x for x in lines if re.match(r"\s+def (\w+)", x) and re.match(r"\s+def (\w+)", x).group(1) in words]
            parts.append(f"{lines[0]}  # members this function uses\n" + "\n".join(fl + ms))
        else:
            parts.append(text)
        seen.add(s)
    calls = set(re.findall(r"\b(\w+)\s*\(", cpp)) - {"if", "for", "while", "switch", "return", "sizeof"}
    sigs = []
    for c in sorted(calls):
        for other in by_short.get(c, [])[:4]:
            if other["mojo"] != fn["mojo"]:
                sigs.append(f"# {other['cpp']}\n" + (f"# (method of {other['owner']})\n" if other["owner"] else "") + other["decl"])
    if sigs:
        parts.append("Functions it may call (declarations):\n" + "\n\n".join(sigs[:40]))
    return "\n\n".join(parts)


def trim_struct(text, words, keep_defs=()):
    """A struct's header plus only the members the C++ names (Mojo names lose their keyword `_`)."""
    lines = text.splitlines()
    head = next((l for l in lines if l.startswith("struct ")), lines[0])
    out = [l for l in lines if l.startswith("@")] + [head]
    for l in lines:
        m = re.match(r"\s+(var|def|comptime) (\w+)", l)
        if m and m.group(2) != "__init__" and (m.group(2).rstrip("_") in words or m.group(2) in keep_defs):
            out.append(l.rstrip())
    return "\n".join(out)


def context_trim(fn, cpp, idx, by_short):
    """Like context(), but every struct shows only the members the C++ names: no __init__ bodies,
    no stub lines, no docstrings, enums only with the constants used."""
    parts = []
    words = set(re.findall(r"\b\w+\b", cpp))
    own = fn["mojo"].split(".")[-1]
    if fn["owner"]:
        parts.append(trim_struct(idx["structs"][fn["owner"]], words, (own,)))
    sig_types = set(re.findall(r"\b([A-Z]\w*__\w+|EnergyPlusData)\b", fn["decl"]))
    state_fields = set(re.findall(r"state\.(data\w+)", cpp))
    want = sig_types | {s for s in idx["structs"] if s.split("__")[-1] in words and len(s.split("__")[-1]) > 3}
    for s in sorted(want - {fn["owner"]}):
        text = idx["structs"].get(s)
        if not text:
            continue
        if s == "EnergyPlusData":
            keep = [l for l in text.splitlines() if any(f"var {f}:" in l for f in state_fields)]
            parts.append("struct EnergyPlusData:\n" + "\n".join(keep))
            for l in keep:
                m = re.search(r"OwnedPointer\[(\w+)\]", l)
                if m and m.group(1) not in want and m.group(1) in idx["structs"]:
                    parts.append(trim_struct(idx["structs"][m.group(1)], words))
        else:
            parts.append(trim_struct(text, words))
    # one level down: the structs of the fields shown (an Array1D[X] field's X), members named only
    shown = {re.match(r"struct (\w+)", p.splitlines()[0] if not p.startswith("@") else p.splitlines()[1]).group(1)
             for p in parts if re.match(r"(@\w+\n)?struct \w+", p)}
    inner = set()
    for p in list(parts):
        for t in re.findall(r"^\s+var \w+: (.*)$", p, re.M):
            inner |= {x for x in re.findall(r"\b([A-Z]\w*__\w+)\b", t) if x in idx["structs"]}
    for s in sorted(inner - shown):
        part = trim_struct(idx["structs"][s], words)
        if part.count("\n") > 0:
            parts.append(part)
    calls = set(re.findall(r"\b(\w+)\s*\(", cpp)) - {"if", "for", "while", "switch", "return", "sizeof"}
    sigs = []
    for c in sorted(calls):
        for other in by_short.get(c, [])[:4]:
            if other["mojo"] != fn["mojo"]:
                sigs.append((f"# method of {other['owner']}\n" if other["owner"] else "") + other["decl"])
    if sigs:
        parts.append("Functions it may call:\n" + "\n".join(sigs[:40]))
    return "\n\n".join(parts)


CTX = context


def cpp_body(cpp):
    """The C++ function's body without comments, unused-parameter casts and blanks; None without braces."""
    t = re.sub(r"//[^\n]*|/\*.*?\*/", "", cpp or "", flags=re.S)
    i, j = t.find("{"), t.rfind("}")
    return re.sub(r"\(\s*void\s*\)\s*\w+\s*;", "", t[i + 1:j]).strip() if 0 <= i < j else None


def template(fn, cpp):
    """The body of a function with one mechanical form, so no model is asked: `new (this) X();` in X."""
    m = re.fullmatch(r"new\s*\(\s*this\s*\)\s*(\w+)\s*\(\s*\)\s*;", cpp_body(cpp) or "")
    if m and fn["owner"] and fn["owner"].split("__")[-1] == m.group(1) and "mut self" in fn["decl"]:
        return [f"    self = {fn['owner']}()"]
    return None


def lint(body, cpp):
    """Mistakes that compile: no code where the C++ has some; an index shifted by one that the C++ does not shift."""
    code = [x for x in (l.split("#")[0].strip() for l in body) if x and not re.fullmatch(r'""".*"""', x)]
    if code in ([], ["pass"]) and cpp_body(cpp):
        return "lint: the body does nothing but the C++ does something. Translate it; never leave `pass` in its place."
    text = "\n".join(body)
    shifted = [g for g in re.findall(r"\[([^\[\]]*?)-\s*1\s*\]", text) if "len(" not in g]  # back() is len(v) - 1
    if shifted and not re.search(r"-\s*1\s*[\])]", cpp):
        return ("lint: an index is shifted by `- 1` but the C++ is not. ObjexxFCL arrays keep their C++ base "
                "(1 by default): C++ `a(i)` is `a[i]`. Only a std::vector (List) or C++ `a[k]` is zero-based.")
    return None


ANON = False
LOCAL = None  # base URL of a local Ollama server (--local), else OpenRouter


def prompt(fid, fn, cpp, idx, by_short, errors=None, previous=None):
    """The user prompt, and the Anon whose restore() maps the reply back (None when not anonymised)."""
    ctx, decl = CTX(fn, cpp, idx, by_short), fn["decl"]
    if ANON:
        an = anon.Anon()
        an.build(ctx, decl, cpp)
        p = ["Names are short tokens (T types, g functions, f fields, k constants, a parameters, v locals); "
             "use them exactly as given.",
             f"Declarations from the Mojo skeleton:\n{an.sub(ctx)}",
             f"C++ to translate:\n{an.sub(cpp, cpp=True)}",
             f"Mojo declaration to fill (copy exactly):\n{an.sub(decl)}"]
        if errors:
            p.append(f"Your previous Mojo:\n{an.sub(previous)}\n\nMojo compiler errors in it:\n{an.sub(errors)}\n\n"
                     "Fix them; reply with the whole def again.")
        return "\n\n".join(p), an
    p = [f"Declarations from the Mojo skeleton:\n{ctx}",
         f"C++ to translate ({fn['cpp']}, {fn['file']}):\n{cpp}",
         f"Mojo declaration to fill (copy exactly):\n{decl}"]
    if IDIOMS == "picked" and picked_idioms(cpp):
        p.insert(0, "Mojo 1.2 idioms this function needs:\n" + "\n".join(picked_idioms(cpp)))
    if errors:
        p.append(f"Your previous Mojo:\n{previous}\n\nMojo compiler errors in it:\n{errors}\n\nFix them; reply with the whole def again.")
    return "\n\n".join(p), None


def extract(reply, fn):
    """The reply's def (with a leading decorator), dedented; None when it has none."""
    text = api_run.clean(reply)
    name = fn["decl"].split("def ", 1)[1].split("(")[0].split("[")[0]
    lines = text.splitlines()
    for i, l in enumerate(lines):
        if re.match(rf"\s*def {re.escape(name)}\b", l):
            pad = len(l) - len(l.lstrip())
            j = i
            while j > 0 and lines[j - 1].strip().startswith("@"):
                j -= 1
            k = i + 1
            while k < len(lines) and (not lines[k].strip() or len(lines[k]) - len(lines[k].lstrip()) > pad):
                k += 1
            body = [x[pad:] if len(x) >= pad else x.lstrip() for x in lines[i + 1:k]]
            return [x for x in body if x.strip() or True]
    return None


def splice(pkg_src, fills, idx):
    """Replace each filled stub's body; returns the new text and {fid: (first, last) line}."""
    lines = pkg_src.splitlines()
    spans, out, i = {}, [], 0
    stub = re.compile(r'^(\s*)raise Error\("not ported: (F\d+)"\)$')
    while i < len(lines):
        m = stub.match(lines[i])
        if m and m.group(2) in fills:
            pad = m.group(1)
            start = len(out) + 1
            body = fills[m.group(2)]
            out += [pad + x if x.strip() else "" for x in body] or [pad + "pass"]
            spans[m.group(2)] = (start - 1, len(out))  # the declaration line is just above
        else:
            out.append(lines[i])
        i += 1
    return "\n".join(out) + "\n", spans


def body_errors(log, text, span, body):
    """The errors inside one spliced body as autofix wants them: (body line, column without the splice's indent, message)."""
    lines, out = text.splitlines(), []
    for l in log.splitlines():
        m = re.match(r"^(.+?):(\d+):(\d+): error: (.*)$", l)
        if m and m.group(1).endswith("__init__.mojo") and span[0] < int(m.group(2)) <= span[1]:
            ln = int(m.group(2))
            i = ln - span[0]
            if i <= len(body):
                out.append((i, int(m.group(3)) - (len(lines[ln - 1]) - len(body[i - 1])), m.group(4)))
    return out


def check(text, prelude, work):
    pkg = os.path.join(work, "ep")
    os.makedirs(pkg, exist_ok=True)
    open(os.path.join(pkg, "__init__.mojo"), "w").write(text)
    open(os.path.join(pkg, "prelude.mojo"), "w").write(prelude)
    # everything of the skeleton package except the two files written above: libm, its tables, objexx/
    # (a missing objexx/ made every check since the ObjexxFCL rebuild fail in the prelude, 2026-11-30)
    src = os.path.join(B, "skeleton", "pkg", "ep")
    for m in os.listdir(src):
        if m in ("__init__.mojo", "prelude.mojo"):
            continue
        s, d = os.path.join(src, m), os.path.join(pkg, m)
        if os.path.isdir(s):
            shutil.rmtree(d, ignore_errors=True)
            shutil.copytree(s, d)
        else:
            shutil.copy(s, d)
    r = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "package", pkg,
                        "-o", os.path.join(work, "ep.mojoc")], capture_output=True, text=True)
    errs = []
    for l in (r.stdout + r.stderr).splitlines():
        m = re.match(r"^(.+?):(\d+):(\d+): error: (.*)$", l)
        if m and m.group(1).endswith("__init__.mojo"):
            errs.append((int(m.group(2)), m.group(4)))
    return r.returncode, errs, r.stdout + r.stderr


def main():
    a = sys.argv
    opt = lambda k, d: a[a.index(k) + 1] if k in a else d
    global CTX, ANON, LOCAL, RULES, RULES_HEAD, IDIOMS
    if "--rules" in a:
        RULES_HEAD = open(opt("--rules", "")).read().rstrip("\n")
        RULES = RULES_HEAD + "\n\n" + open(os.path.join(HERE, "idioms.md")).read()
    IDIOMS = opt("--idioms", "current")  # all of idioms.md in the system prompt, none, or the function's own ("picked")
    if IDIOMS != "current":
        RULES = RULES_HEAD
    shown, keep_best = int(opt("--errors-shown", "12")), "--keep-best" in a  # errors in a repair prompt; the body with fewest
    best, nerr = {}, {}
    LOCAL = opt("--local", None)
    ANON = "--anon" in a
    raw = "--raw" in a  # the replies as they are: no template, no lint for an empty body, no autofix
    CTX = context if opt("--ctx", "trim") == "full" else context_trim  # trim won the A/B (STRATEGY.md)
    if opt("--ctx", "trim") == "graph":  # trim plus resolved callees and already-ported neighbours (graphctx.py)
        import graphctx
        CTX = graphctx.make(context_trim, cpp_text)
    model, repair, budget = opt("--model", "deepseek/deepseek-v4.1-flash"), int(opt("--repair", "1")), float(opt("--budget", "0.5"))
    run = opt("--run", time.strftime("pilot-%H%M%S"))
    work = os.path.join(B, "fill", run)
    os.makedirs(work, exist_ok=True)
    idx = json.load(open(os.path.join(B, "skeleton_index.json")))
    by_short = {}
    for f in idx["functions"].values():
        by_short.setdefault(f["cpp"].split("::")[-1], []).append(f)
    base_src = open(os.path.join(B, "skeleton", "pkg", "ep", "__init__.mojo")).read()
    prelude = open(os.path.join(B, "skeleton", "pkg", "ep", "prelude.mojo")).read()
    # bodies accepted by earlier runs are part of the base, so the package grows run by run
    store_path = os.path.join(B, "bodies.json")
    store = json.load(open(store_path)) if os.path.exists(store_path) else {}
    # ids are assigned in emission order and may move when the skeleton is regenerated: re-key by USR,
    # and drop a body whose declaration changed (it was written against the old one)
    by_usr = {f["usr"]: k for k, f in idx["functions"].items()}
    moved = {}
    for v in store.values():
        k = by_usr.get(v["usr"])
        if k and idx["functions"][k]["decl"] == v["decl"]:
            moved[k] = v
    if len(moved) != len(store):
        print(f"{len(store) - len(moved)} stored bodies dropped: their declaration changed or is gone")
    store = moved
    if store:
        # an experiment (--no-store) on given ids works on their stubs, not on their stored bodies
        exp = set(x for x in opt("--ids", "").split(",") if x) if "--no-store" in a else set()
        base_src, _ = splice(base_src, {k: v["body"] for k, v in store.items() if k not in exp}, idx)
    print(f"{len(store)} bodies already accepted")
    if "--ids" in a:
        pick = [x for x in opt("--ids", "").split(",") if x]
    else:
        rnd = random.Random(int(opt("--seed", "1")))
        ph_names = set(re.findall(r"^struct (\w+)", open(os.path.join(B, "skeleton", "pkg", "ep", "prelude.mojo")).read(), re.M))
        ph_re = re.compile(r"\b(" + "|".join(sorted(ph_names, key=len, reverse=True)) + r")\b")
        cands = []
        for k, f in idx["functions"].items():
            if k in store:
                continue
            cpp = cpp_text(f)
            if not cpp or not f["file"].startswith("src/EnergyPlus/") or len(cpp.splitlines()) > 80:
                continue
            if re.search(r"EPVector|pow_\d|fmt::|print\(|format\(|std::(map|set|function)|goto|\[&|\[=|nlohmann|json", cpp):
                continue
            if "--no-placeholders" in a and ph_re.search(context(f, cpp, idx, by_short) + f["decl"]):
                continue  # pilot: the placeholders have no API yet, so such bodies cannot compile
            cands.append(k)
        rnd.shuffle(cands)
        pick = cands[:int(opt("--pick", "20"))]
        print(f"{len(cands)} candidate functions (no ObjexxFCL, no std::map/function, <= 80 lines); picked {len(pick)}")
        if "--dry" in a:
            return
    s = {"temperature": 0.0, "seed": 0, "max_tokens": 4000}
    spent, calls, fills, replies, cpps = 0.0, [], {}, {}, {}
    for k in pick:
        cpps[k] = cpp_text(idx["functions"][k])
    rounds = []
    errors_of, fixed = {}, {}
    templated = {} if raw else {k: t for k in pick if (t := template(idx["functions"][k], cpps[k]))}
    fills.update(templated)
    todo = [k for k in pick if k not in templated]
    fields = {st: {m for _, m, _, _ in fl} for st, fl in idx["fields"].items()}
    for rnd_i in range(1 + repair):
        if spent > budget:
            break
        def one(k):
            fn = idx["functions"][k]
            p, an = prompt(k, fn, cpps[k], idx, by_short, errors_of.get(k), "\n".join(fills.get(k) or []) if k in errors_of else None)
            if "--prompts-only" in a:  # for a generator outside WSL (local Ollama on Windows): prompts out, nothing called
                return k, p, "", None, "prompts-only"
            if "--replies" in a:  # replies another program wrote for these prompts (reply-r<round>-<id>.txt)
                rp = os.path.join(opt("--replies", ""), f"reply-r{rnd_i}-{k}.txt")
                return k, p, open(rp).read() if os.path.exists(rp) else "", None, "file"
            text, usage, finish = api_run.call(model, "none", p, LOCAL, s, (), RULES)
            if an and text:
                open(os.path.join(work, f"reply-anon-r{rnd_i}-{k}.txt"), "w").write(text)
                text = an.restore(text)
            return k, p, text, usage, finish
        with cf.ThreadPoolExecutor(16) as ex:
            for k, p, text, usage, finish in ex.map(one, todo):
                cost = (usage or {}).get("cost_usd") or 0.0
                spent += cost
                calls.append({"id": k, "round": rnd_i, "prompt_chars": len(p), "usage": usage, "finish": finish})
                body = extract(text or "", idx["functions"][k])
                replies[(k, rnd_i)] = text
                if body is not None:
                    fills[k] = body
                    fixed.pop(k, None)
                open(os.path.join(work, f"reply-r{rnd_i}-{k}.txt"), "w").write(text or "")
                open(os.path.join(work, f"prompt-r{rnd_i}-{k}.txt"), "w").write(p)
        if "--prompts-only" in a:
            open(os.path.join(work, "system.txt"), "w").write(RULES)
            print(f"wrote {len(todo)} prompts and system.txt to {work}")
            return
        # check all current fills together; drop the ones with errors and check again until clean
        active = {k: v for k, v in fills.items()}
        bad = {}
        for k in list(active):  # lints the compiler cannot see
            msg = lint(active[k], cpps[k])
            if msg and not (raw and "does nothing" in msg):
                bad[k] = msg
                nerr[k] = 99
                active.pop(k)
        # until the package is clean: Mojo reports only part of a large error set per run, so a capped
        # number of passes accepted bodies that still failed (`= true` reached the store, 2026-11-30)
        while True:
            text, spans = splice(base_src, active, idx)
            rc, errs, log = check(text, prelude, work)
            if rc == 0 and not errs:
                break
            hit = {}
            for ln, msg in errs:
                for k, (lo, hi) in spans.items():
                    if lo <= ln <= hi:
                        hit.setdefault(k, []).append(f"line {ln - lo}: {msg}")
            if not hit:  # the package fails outside the new bodies: accept none of them
                open(os.path.join(work, "unmapped.log"), "w").write(log)
                print(f"errors outside filled bodies (rc {rc}, {len(errs)} errors); nothing accepted; see unmapped.log")
                for k in active:
                    bad[k] = "the package failed outside this body; not checked"
                active = {}
                break
            for k, e in hit.items():
                # a free repair of this body, if a rule knows one; its next check decides whether it was right
                if not raw and len(fixed.get(k, [])) < 24:
                    new, rules = autofix.fix(active[k], body_errors(log, text, spans[k], active[k]), fields.get, cpps[k])
                    if rules:
                        active[k] = fills[k] = new
                        fixed.setdefault(k, []).extend(rules)
                        continue
                bad[k], nerr[k] = "\n".join(e[:shown]), len(e)
                active.pop(k, None)
        compiled = sorted(active)
        rounds.append({"round": rnd_i, "sent": len(todo), "with_def": sum(1 for k in todo if k in fills),
                       "compiled": len([k for k in compiled if k in pick]), "spent": round(spent, 5)})
        print(f"round {rnd_i}: sent {len(todo)}, replies with def {rounds[-1]['with_def']}, "
              f"compiling now {rounds[-1]['compiled']}/{len(pick)}, spent ${spent:.4f}")
        for k in bad if keep_best else ():  # a worse body is not the base of the next repair
            if k in best and nerr.get(k, 99) > best[k][0]:
                fills[k], bad[k] = best[k][1], best[k][2]
            elif k in fills:
                best[k] = (nerr.get(k, 99), fills[k], bad[k])
        errors_of = bad
        todo = [k for k in pick if k in bad or k not in fills]
        for k in bad:
            pass
        fills = {k: v for k, v in fills.items()}
        if not todo:
            break
    if "--next-prompts" in a and "--replies" in a:  # the prompts of the round after the last, for a generator outside WSL
        for k in todo:
            p, _ = prompt(k, idx["functions"][k], cpps[k], idx, by_short, errors_of.get(k), "\n".join(fills.get(k) or []) if k in errors_of else None)
            open(os.path.join(work, f"prompt-r{repair + 1}-{k}.txt"), "w").write(p)
    final_ok = [k for k in pick if k in fills and k not in errors_of]
    json.dump({"model": model, "pick": pick, "rounds": rounds, "compiled": final_ok, "errors": errors_of,
               "bodies": {k: fills[k] for k in final_ok}, "templated": sorted(templated), "autofixed": fixed,
               "spent": spent, "calls": calls}, open(os.path.join(work, "result.json"), "w"), indent=1)
    new = {k: {"body": fills[k], "usr": idx["functions"][k]["usr"], "decl": idx["functions"][k]["decl"],
               "model": model, "run": run, "status": "compiled"}  # compiled, not yet checked against recorded cases
           for k in (final_ok if "--no-store" not in a else [])}
    size = store_mod.update(add=new, why=f"fill {run}") if new else len(store_mod.load())
    if not raw:
        print(f"from templates {sum(k in templated for k in final_ok)}, compile after autofix {sum(k in fixed for k in final_ok)}")
    print(f"final: {len(final_ok)}/{len(pick)} compile, ${spent:.4f}; store now {size}; {work}")


if __name__ == "__main__":
    main()
