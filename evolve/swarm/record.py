"""Record every function of a slice from the original EnergyPlus C++ (swarm benchmark, Task 1).

Usage: evolve/swarm/record.py <slice>

The slice's sources are copied from the EnergyPlus fork into evolve/swarm/.build/<slice>/. libclang
renames each listed function to <name>__rec and adds a wrapper under the original name that logs
the call (rec/rec.hh); classes get a rec_self__() that encodes their fields. The copies are built
with g++ (-O1 -ffp-contract=off, as the Mojo side builds with --fp-mode contract=off) together
with the slice's inputs.cpp, run once, and the log is split into slices/<slice>/cases/<key>.jsonl:
up to CASES_PER_FUNCTION calls per function, each with the calls it made (its replay table).

A function's key is its qualified name, with ~k for the k-th overload in source order.
"""
import collections, hashlib, json, os, re, shutil, subprocess, sys

try:
    import clang.cindex as ci
except ImportError:  # needed only to read C++ (main); judge.py and swarm.py import the helpers
    ci = None

SW = os.path.dirname(os.path.abspath(__file__))
EP = os.path.expanduser("~/github/EnergyPlus")
RESOURCE = "/usr/lib/llvm-18/lib/clang/18"
CASES_PER_FUNCTION = 32
# A replay stub tells calls with the same arguments apart by evaluating a function-typed argument
# where the C++ first did (SolveRoot: at both bounds; one alone is often infinite for all calls).
REPLAY_EVALS = 2
THIRD = [os.path.join(EP, "third_party", d) for d in ("nlohmann", "fast_float", "milo", "ObjexxFCL/src", "")]


def qualified(c):
    parts = []
    while c is not None and c.kind != ci.CursorKind.TRANSLATION_UNIT:
        if c.spelling:
            parts.append(c.spelling)
        c = c.semantic_parent
    return "::".join(reversed(parts))


def is_mut_ref(t):
    return t.kind == ci.TypeKind.LVALUEREFERENCE and not t.get_pointee().is_const_qualified()


def walk(c):
    yield c
    for k in c.get_children():
        yield from walk(k)


class Edits:
    """Byte-offset insertions and replacements per file, applied back to front."""

    def __init__(self):
        self.by_file = collections.defaultdict(list)

    def add(self, path, start, end, text):
        self.by_file[os.path.realpath(path)].append((start, end, text))

    def apply(self):
        for path, es in self.by_file.items():
            raw = open(path, "rb").read()
            for start, end, text in sorted(set(es), key=lambda e: (e[0], e[1]), reverse=True):
                raw = raw[:start] + text.encode() + raw[end:]
            open(path, "wb").write(raw)


def extract(rel, names, namespace, prelude):
    """The listed functions of a file too entangled to compile here, cut out by the line ranges
    of the clang chunk index (evolve/chunks/energyplus.json)."""
    index = json.load(open(os.path.join(os.path.dirname(SW), "chunks", "energyplus.json")))
    lines = open(os.path.join(EP, rel)).read().split("\n")
    fname = rel.replace("src/EnergyPlus/", "", 1)
    out = [prelude, f"namespace {namespace} {{\n"]
    for n in names:
        c = [c for c in index["chunks"] if c["kind"] == "function" and c["name"] == n and c["file"] == fname]
        if len(c) != 1:
            sys.exit(f"{n}: {len(c)} chunks in {fname}")
        a, b = c[0]["lines"]
        out.append("\n".join(lines[a - 1:b]) + "\n\n")
    out.append(f"}} // namespace {namespace}\n")
    return "".join(out)


def wrapper(key, c, raw, is_method, static, outs=()):
    """`outs`: positions of pure output parameters, whose value on entry is not read (and may be
    uninitialised), so it is recorded as null."""
    params = list(c.get_arguments())
    body = next(k for k in c.get_children() if k.kind == ci.CursorKind.COMPOUND_STMT)
    sig = raw[c.extent.start.offset:body.extent.start.offset].decode()
    has_state = any("EnergyPlusData" in p.type.spelling for p in params)
    state = next((p.spelling for p in params if "EnergyPlusData" in p.type.spelling), None)
    enc_args, after_args, call_args, pre = [], [], [], []
    for i, p in enumerate(params):
        t = p.type.spelling
        if i in outs:
            enc_args.append("nullptr")
            after_args.append(f"rec::enc({p.spelling})")
            call_args.append(p.spelling)
        elif "EnergyPlusData" in t:
            enc_args.append("nullptr")
            after_args.append("nullptr")
            call_args.append(p.spelling)
        elif "std::function" in t:
            enc_args.append("nullptr")
            after_args.append("nullptr")
            pre.append(f"auto W__{p.spelling} = F__.watch({p.spelling});")
            call_args.append(f"W__{p.spelling}")
        else:
            enc_args.append(f"rec::enc({p.spelling})")
            after_args.append(f"rec::enc({p.spelling})" if is_mut_ref(p.type) else "nullptr")
            call_args.append(p.spelling)
    self_ = is_method and not static
    lines = [f'rec::Frame F__("{key}");']
    if has_state:
        lines.append(f'F__.r["state"] = rec::enc_state({state});')
    if self_:
        lines.append('F__.r["self"] = rec_self__();')
    lines.append(f'F__.r["args"] = rec::J::array({{{", ".join(enc_args)}}});')
    lines += pre
    after = [f'F__.r["args_after"] = rec::J::array({{{", ".join(after_args)}}});']
    if self_:
        after.append('F__.r["self_after"] = rec_self__();')
    if has_state:
        after.append(f'F__.r["state_after"] = rec::enc_state({state});')
    lines.append("auto after__ = [&]() { " + " ".join(after) + " };")
    call = f'{c.spelling}__rec({", ".join(call_args)})'
    if c.result_type.kind == ci.TypeKind.VOID:
        lines.append(f"try {{ {call}; after__(); return; }}")
    else:
        lines.append(f'try {{ decltype(auto) R__ = {call}; after__(); F__.r["out"] = rec::enc(R__); return R__; }}')
    lines.append('catch (...) { after__(); F__.r["raised"] = rec::what(std::current_exception()); throw; }')
    return sig + "{\n    " + "\n    ".join(lines) + "\n}\n"


def rewrite(path, keys_wanted, args, edits, classes, seen, outs):
    tu = ci.Index.create().parse(path, args=args)
    errors = [str(d) for d in tu.diagnostics if d.severity >= ci.Diagnostic.Error]
    if errors:
        sys.exit(f"libclang cannot parse {path}:\n" + "\n".join(errors[:8]))
    counts = collections.Counter()
    defs = []
    for c in walk(tu.cursor):
        if c.kind not in (ci.CursorKind.FUNCTION_DECL, ci.CursorKind.CXX_METHOD) or not c.is_definition():
            continue
        if not c.location.file or os.path.realpath(c.location.file.name) not in seen["files"]:
            continue
        ident = (os.path.realpath(c.location.file.name), c.location.offset)
        if ident in seen["defs"]:
            continue
        seen["defs"].add(ident)
        defs.append(c)
    for c in sorted(defs, key=lambda c: (c.location.file.name, c.location.offset)):
        q = qualified(c)
        counts[q] += 1
        key = q if f"{q}~2" not in keys_wanted and f"{q}~1" not in keys_wanted else f"{q}~{counts[q]}"
        if key not in keys_wanted:
            continue
        seen["keys"].add(key)
        f = c.location.file.name
        raw = open(f, "rb").read()
        is_method = c.kind == ci.CursorKind.CXX_METHOD
        static = is_method and c.is_static_method()
        name_end = c.location.offset + len(c.spelling)
        edits.add(f, name_end, name_end, "__rec")
        edits.add(f, c.extent.end.offset, c.extent.end.offset, "\n" + wrapper(key, c, raw, is_method, static, outs.get(key, ())))
        if is_method:
            cls = c.semantic_parent
            classes[(os.path.realpath(cls.location.file.name), cls.extent.end.offset)] = cls
            canon = c.canonical
            if canon != c:  # an out-of-class definition: declare <name>__rec in the class
                hf = canon.location.file.name
                hraw = open(hf, "rb").read()
                text = hraw[canon.extent.start.offset:canon.extent.end.offset].decode()
                base = canon.extent.start.offset
                cut = []
                for p in canon.get_children():
                    if p.kind == ci.CursorKind.PARM_DECL:
                        for d in p.get_children():
                            if d.kind.is_expression():
                                s = hraw.rfind(b"=", p.extent.start.offset, d.extent.start.offset)
                                cut.append((s - base, d.extent.end.offset - base))
                for s, e in sorted(cut, reverse=True):
                    text = text[:s] + text[e:]
                n0 = canon.location.offset - base
                text = text[:n0] + c.spelling + "__rec" + text[n0 + len(c.spelling):]
                semi = hraw.index(b";", canon.extent.end.offset) + 1
                edits.add(hf, semi, semi, "\n    " + text + ";")


def self_encoder(cls, skip):
    fields = [k.spelling for k in cls.get_children() if k.kind == ci.CursorKind.FIELD_DECL and k.spelling not in skip]
    items = ", ".join(f'{{"{f}", rec::enc({f})}}' for f in fields)
    return f"\npublic:\n    nlohmann::json rec_self__() const {{ return rec::J{{{items}}}; }}\n"


def build_and_run(sl, work):
    src = os.path.join(work, "src")
    shutil.rmtree(work, ignore_errors=True)
    os.makedirs(src)
    shutil.copy(os.path.join(SW, "rec", "rec.hh"), work)
    shutil.copy(os.path.join(SW, "slices", sl["name"], "rec_slice.hh"), work)
    shim = os.path.join(SW, "slices", sl["name"], "shim")
    incs = ([f"-I{shim}"] if os.path.isdir(shim) else []) + [f"-I{work}", f"-I{src}"] + \
        [f"-I{os.path.join(EP, 'src')}"] + [f"-I{d}" for d in THIRD]
    args = ["-std=c++20", "-resource-dir", RESOURCE, "-x", "c++"] + incs + sl.get("cxxflags", [])
    for h in sl.get("headers", []):
        d = os.path.join(src, h.replace("src/", "", 1))
        os.makedirs(os.path.dirname(d), exist_ok=True)
        open(d, "w").write('#include "rec.hh"\n' + open(os.path.join(EP, h)).read())
    units = []
    for s in sl["sources"]:
        d = os.path.join(src, s["path"].replace("src/", "", 1))
        os.makedirs(os.path.dirname(d), exist_ok=True)
        if "extract" in s:
            text = extract(s["path"], s["extract"], s["namespace"], s["prelude"])
        else:
            text = open(os.path.join(EP, s["path"])).read()
        open(d, "w").write('#include "rec.hh"\n#include "rec_slice.hh"\n' + text)
        units.append(d)
    seen = {"files": {os.path.realpath(u) for u in units} |
            {os.path.realpath(os.path.join(src, h.replace("src/", "", 1))) for h in sl.get("headers", [])},
            "defs": set(), "keys": set()}
    edits, classes = Edits(), {}
    for u in units:
        rewrite(u, set(sl["functions"]), args, edits, classes, seen, sl.get("out_params", {}))
    missing = set(sl["functions"]) - seen["keys"]
    if missing:
        sys.exit(f"functions not found in the sources: {sorted(missing)}")
    for (f, end), cls in classes.items():
        brace = open(f, "rb").read().rindex(b"}", 0, end)
        edits.add(f, brace, brace, self_encoder(cls, set(sl.get("skip_fields", []))))
    edits.apply()
    exe = os.path.join(work, "record")
    cmd = ["g++", "-std=c++20", "-O1", "-ffp-contract=off", "-w"] + incs + sl.get("cxxflags", []) + \
        units + [os.path.join(SW, "slices", sl["name"], "inputs.cpp")] + sl.get("ldflags", []) + ["-o", exe]
    b = subprocess.run(cmd, capture_output=True, text=True)
    if b.returncode != 0:
        sys.exit("the recording build failed:\n" + b.stderr[-4000:])
    log = os.path.join(work, "log.jsonl")
    r = subprocess.run([exe], env=dict(os.environ, REC_LOG=log), capture_output=True, text=True,
                       cwd=os.path.join(SW, "slices", sl["name"]), timeout=600)
    if r.returncode != 0:
        sys.exit(f"the recording run failed (exit {r.returncode}):\n{r.stderr[-2000:]}")
    return log


FIELDS = ("caller", "args", "self", "args_after", "self_after", "state", "state_after", "out", "raised")


def compact(r, evals=None):
    d = {"fn": r["fn"], **{k: r[k] for k in FIELDS}}
    d["evals"] = r["evals"] if evals is None else r["evals"][:evals]
    return d


def shape(v):
    """A coarse outcome class, so that rare outcomes (text from a number parser, an infinity, a
    raise) are kept when calls are sampled."""
    if isinstance(v, dict):
        return "{" + ",".join(f"{k}:{shape(x)}" for k, x in sorted(v.items())[:6]) + "}"
    if isinstance(v, list):
        return "[" + ",".join(sorted({shape(x) for x in v})[:6]) + "]"
    return type(v).__name__


def outcome(r):
    """The class of a call's outcome: its caller, whether it raised, and its result -- a string,
    flag or marker result by value, a number or a container by shape -- and the shape of what it
    changed."""
    o = r["out"]
    k = json.dumps(o, sort_keys=True) if isinstance(o, (str, bool, dict)) or o is None else shape(o)
    return json.dumps([r["caller"], r["raised"] is not None, k, shape(r["args_after"]), shape(r["self_after"])])


def select(recs):
    """Up to CASES_PER_FUNCTION distinct calls. Calls are grouped by outcome class; groups are
    taken rarest first, round robin, each group's calls spread evenly over the run, so a branch
    reached once is kept and common branches are sampled across their inputs."""
    distinct, keys = [], set()
    for r in recs:
        k = json.dumps([r["args"], r["self"], r["state"]], sort_keys=True)
        if k not in keys:
            keys.add(k)
            distinct.append(r)
    groups = collections.defaultdict(list)
    for r in distinct:
        groups[outcome(r)].append(r)
    queues = []
    for g in sorted(groups, key=lambda g: (len(groups[g]), groups[g][0]["id"])):
        rs = groups[g]
        want = min(len(rs), CASES_PER_FUNCTION)
        idx = sorted({round(i * (len(rs) - 1) / max(want - 1, 1)) for i in range(want)})
        queues.append([rs[i] for i in idx])
    picks = []
    while len(picks) < CASES_PER_FUNCTION and any(queues):
        for q in queues:
            if q and len(picks) < CASES_PER_FUNCTION:
                picks.append(q.pop(0))
    return sorted(picks, key=lambda r: r["id"])


def split(sl, log):
    recs, blobs = [], {}
    for line in open(log, encoding="utf-8"):
        o = json.loads(line)
        if "blob" in o:
            blobs[o["blob"]] = o["text"] if "text" in o else o["json"]
        else:
            recs.append(o)
    recs.sort(key=lambda r: r["id"])
    children = collections.defaultdict(list)
    for r in recs:
        if r["parent"] is not None:
            children[r["parent"]].append(r)
    by_fn = collections.defaultdict(list)
    for r in recs:
        by_fn[r["fn"]].append(r)
    out = os.path.join(SW, "slices", sl["name"], "cases")
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    used, counts = set(), {}
    for key in sl["functions"]:
        cases = []
        for r in select(by_fn.get(key, [])):
            calls = []
            for ch in children[r["id"]]:
                calls.append(compact(ch, evals=REPLAY_EVALS))
                if ch["evals"]:  # what the replay stub's evaluations of a function argument call
                    calls += [compact(g, evals=REPLAY_EVALS) for g in children[ch["id"]] if g["via"] < REPLAY_EVALS]
            cases.append({**{k: r[k] for k in FIELDS}, "evals": r["evals"], "calls": calls})
        text = "".join(json.dumps(c, ensure_ascii=False) + "\n" for c in cases)
        used |= set(re.findall(r'"\$(?:str|json)": "(j?[0-9a-f]{15,16})"', text))
        open(os.path.join(out, key + ".jsonl"), "w", encoding="utf-8").write(text)
        counts[key] = (len(cases), len(by_fn.get(key, [])))
    # A JSON blob's strings may be blobs themselves.
    for k in [k for k in used if k.startswith("j")]:
        used |= set(re.findall(r'"\$str": "([0-9a-f]{16})"', json.dumps(blobs[k])))
    json.dump({k: blobs[k] for k in sorted(used)}, open(os.path.join(out, "_blobs.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=0)
    return counts, len(recs)


def main():
    if ci is None:  # re-run under uv with libclang
        os.execvp("uv", ["uv", "run", "--no-project", "--with", "libclang==18.1.1", "python", *sys.argv])
    name = sys.argv[1]
    sl = json.load(open(os.path.join(SW, "slices", name, "slice.json")))
    log = build_and_run(sl, os.path.join(SW, ".build", name))
    counts, total = split(sl, log)
    for k, (n, all_) in counts.items():
        print(f"{n:3d} cases of {all_:7d} calls  {k}")
    print(f"recorded {name}: {total} calls, {sum(n for n, _ in counts.values())} cases over {len(counts)} functions")


if __name__ == "__main__":
    main()
