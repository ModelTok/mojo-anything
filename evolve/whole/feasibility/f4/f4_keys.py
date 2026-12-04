"""F4: typed, order-preserving AST keys of every skeleton function with a body in src/EnergyPlus.

Usage: uv run --no-project --with libclang==18.1.1 python evolve/whole/feasibility/f4/f4_keys.py [--jobs J]

For each function: a pre-order walk of its body's AST. Every node emits its kind, the canonical type
of an expression or declaration, the operator of a unary/binary/compound operator, and, for a
reference to a declaration, a role token numbered by first occurrence within the function
(param, local, field, state = field of EnergyPlusData, func, type, enum, global). Literals become
`lit:<canonical type>`. Nothing is reordered or simplified.
Writes keys.json: {F: {"key": sha1, "len": nodes, "lines": n, "roles": {token: [cpp name, usr]},
"lits": [spellings in order], "file": ...}} and missing.json (functions not reached).
"""
import hashlib, json, os, sys, time
from concurrent.futures import ProcessPoolExecutor, as_completed

HERE = os.path.dirname(os.path.abspath(__file__))
WHOLE = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, WHOLE)
import typemodel as tm  # noqa: E402  (re-execs under uv when clang is missing)
ci = tm.ci
EP = tm.EP
K = ci.CursorKind

LITS = {K.INTEGER_LITERAL, K.FLOATING_LITERAL, K.STRING_LITERAL, K.CHARACTER_LITERAL, K.CXX_BOOL_LITERAL_EXPR,
        K.IMAGINARY_LITERAL, K.CXX_NULL_PTR_LITERAL_EXPR}
REFS = {K.DECL_REF_EXPR, K.MEMBER_REF_EXPR, K.MEMBER_REF, K.TYPE_REF, K.TEMPLATE_REF, K.NAMESPACE_REF,
        K.OVERLOADED_DECL_REF, K.VARIABLE_REF, K.CALL_EXPR}
OPS = {K.BINARY_OPERATOR, K.COMPOUND_ASSIGNMENT_OPERATOR, K.UNARY_OPERATOR, K.CXX_UNARY_EXPR}


def role(ref, fn):
    k = ref.kind
    if k in (K.PARM_DECL,):
        p = ref.semantic_parent
        return "param" if p is not None and p.get_usr() == fn.get_usr() else "local"
    if k == K.VAR_DECL:
        p = ref.semantic_parent
        if p is not None and p.kind in (K.NAMESPACE, K.TRANSLATION_UNIT, K.STRUCT_DECL, K.CLASS_DECL):
            return "global"
        return "local"
    if k == K.FIELD_DECL:
        p = ref.semantic_parent
        return "state" if p is not None and p.spelling == "EnergyPlusData" else "field"
    if k == K.ENUM_CONSTANT_DECL:
        return "enum"
    if k in tm.FUN:
        return "func"
    if k in tm.REC or k in (K.ENUM_DECL, K.TYPEDEF_DECL, K.TYPE_ALIAS_DECL, K.TEMPLATE_TYPE_PARAMETER):
        return "type"
    if k == K.NAMESPACE:
        return "ns"
    return "other"


def body_key(fn):
    body = next((c for c in fn.get_children() if c.kind == K.COMPOUND_STMT), None)
    if body is None:
        return None
    toks = list(body.get_tokens())
    off = [t.extent.start.offset for t in toks]
    import bisect
    tok_at = lambda o: toks[bisect.bisect_left(off, o)].spelling if bisect.bisect_left(off, o) < len(toks) else ""
    out, roles, num, lits = [], {}, {}, []

    def tokname(r):
        u = r.get_usr() or (r.spelling + "@" + str(r.location.offset))
        rl = role(r, fn)
        if rl in ("ns",):
            return "ns"
        lf = r.location.file
        if rl in ("func", "type", "global", "enum", "field", "other") and (
                lf is None or "/src/EnergyPlus/" not in lf.name):
            return "api:" + tm.qual(r)  # std / ObjexxFCL / third-party API: kept by name, as anon.py keeps it
        key = (rl, u)
        if key not in num:
            n = sum(1 for x in num if x[0] == rl)
            num[key] = f"{rl}{n}"
            roles[num[key]] = [tm.qual(r) if rl in ("func", "type", "global", "enum") else r.spelling, u, rl]
        return num[key]

    def walk(c):
        k = c.kind
        item = [k.name]
        if k.is_expression() or k.is_declaration():
            t = c.type
            if t.kind != ci.TypeKind.INVALID:
                item.append(t.get_canonical().spelling)
        if k in LITS:
            sp = [t.spelling for t in c.get_tokens()]
            lits.append(" ".join(sp))
            item = ["lit", c.type.get_canonical().spelling]
            out.append("|".join(item))
            return
        if k in OPS:
            ch = list(c.get_children())
            if k == K.UNARY_OPERATOR or k == K.CXX_UNARY_EXPR:
                first = tok_at(c.extent.start.offset)
                item.append(first if not ch or first != tok_at(ch[0].extent.start.offset) else "post" + tok_at(c.extent.end.offset - 1))
                if ch and first == tok_at(ch[0].extent.start.offset):
                    # postfix: the operator is the last token
                    ends = [t.spelling for t in c.get_tokens()]
                    item[-1] = "post" + (ends[-1] if ends else "")
            elif ch:
                item.append(tok_at(ch[0].extent.end.offset))
        if k == K.VAR_DECL or k == K.PARM_DECL:
            item.append(tokname(c))
        elif k in REFS or k == K.CALL_EXPR:
            r = c.referenced
            if r is not None and r.kind != K.NO_DECL_FOUND:
                item.append(tokname(r))
            elif c.spelling:
                item.append("name:" + c.spelling)  # unresolved (dependent) name: keep it
        out.append("|".join(item))
        kids = list(c.get_children())
        out.append("(" if kids else "")
        for x in kids:
            walk(x)
        if kids:
            out.append(")")

    walk(body)
    s = "\n".join(x for x in out if x)
    return {"key": hashlib.sha1(s.encode()).hexdigest(), "len": len(out), "roles": roles, "lits": lits, "text": s}


def work(entry, targets):
    t0 = time.time()
    idx = ci.Index.create()
    try:
        tu = idx.parse(entry["file"], args=tm.args_of(entry))
    except ci.TranslationUnitLoadError as e:
        return {}, [str(e)]
    want = {(os.path.join(EP, f), s): (fid, usr) for fid, (f, s, usr) in targets.items()}
    files = {os.path.join(EP, f) for f, _, _ in targets.values()}
    found = {}

    def visit(c):
        for k in c.get_children():
            lf = k.location.file
            if lf is None or lf.name not in files:
                continue
            if k.kind in (K.NAMESPACE, K.LINKAGE_SPEC, K.UNEXPOSED_DECL) or (k.kind in tm.REC and k.is_definition()):
                visit(k)
            if k.kind in tm.FUN and k.is_definition():
                hit = want.get((lf.name, k.extent.start.line))
                if hit and hit[0] not in found:
                    try:
                        r = body_key(k)
                    except Exception as e:  # noqa: BLE001
                        r = {"error": repr(e)}
                    if r:
                        r["usr_match"] = k.get_usr() == hit[1]
                        found[hit[0]] = r
    visit(tu.cursor)
    return found, [f"{entry['file']} {time.time() - t0:.0f}s"]


def main():
    jobs = int(sys.argv[sys.argv.index("--jobs") + 1]) if "--jobs" in sys.argv else 16
    idx = json.load(open(os.path.join(tm.OUT, "skeleton_index.json")))
    db = json.load(open(os.path.join(tm.BUILD, "compile_commands.json")))
    by_file = {os.path.abspath(os.path.join(e["directory"], e["file"])): e for e in db}
    tasks = {}
    lines = {}
    for fid, f in idx["functions"].items():
        b = f.get("body")
        if not b or not b["file"].startswith("src/EnergyPlus/"):
            continue
        lines[fid] = b["end"] - b["start"] + 1
        src = os.path.join(EP, b["file"])
        if not src.endswith((".cc", ".cpp")):
            src = os.path.splitext(src)[0] + ".cc"  # a header's functions are read from its own .cc
        if src not in by_file:
            continue
        tasks.setdefault(src, {})[fid] = (b["file"], b["start"], f["usr"])
    if "--unit" in sys.argv:
        s = sys.argv[sys.argv.index("--unit") + 1]
        found, _ = work(dict(by_file[s], file=s), tasks[s])
        json.dump(found, open(os.path.join(HERE, "parts", os.path.basename(s) + ".json"), "w"))
        return
    print(f"{len(lines)} functions with bodies in src/EnergyPlus; {sum(map(len, tasks.values()))} reachable via {len(tasks)} units")
    res = {}
    parts = os.path.join(HERE, "parts")
    os.makedirs(parts, exist_ok=True)
    todo = {}
    for s, t in list(tasks.items())[:int(os.environ.get("LIMIT", "100000"))]:
        p = os.path.join(parts, os.path.basename(s) + ".json")
        if os.path.exists(p):  # resume: a unit already keyed by an earlier run
            res.update(json.load(open(p)))
        else:
            todo[s] = t
    print(f"{len(tasks) - len(todo)} units resumed, {len(todo)} to parse with {jobs} workers", flush=True)
    # one process per unit (a libclang crash or hang loses that unit only), 3 GB address-space cap each
    import resource, subprocess
    from concurrent.futures import ThreadPoolExecutor

    def one(s):
        def cap():
            resource.setrlimit(resource.RLIMIT_AS, (3 << 30, 3 << 30))
        try:
            r = subprocess.run([sys.executable, __file__, "--unit", s], preexec_fn=cap, capture_output=True,
                               text=True, timeout=1200)
            return s, r.returncode, (r.stderr or "")[-300:]
        except subprocess.TimeoutExpired:
            return s, "timeout", ""
    with ThreadPoolExecutor(jobs) as ex:
        for i, (s, rc, err) in enumerate(ex.map(one, todo)):
            p = os.path.join(parts, os.path.basename(s) + ".json")
            if os.path.exists(p):
                res.update(json.load(open(p)))
            print(i, len(res), os.path.basename(s), rc, err.strip().splitlines()[-1:] if rc else "", flush=True)
    for fid, r in res.items():
        r["lines"] = lines[fid]
    json.dump(res, open(os.path.join(HERE, "keys.json"), "w"))
    json.dump(sorted(set(lines) - set(res)), open(os.path.join(HERE, "missing.json"), "w"))
    print(f"keyed {len(res)}; missing {len(set(lines) - set(res))}")


if __name__ == "__main__":
    main()
