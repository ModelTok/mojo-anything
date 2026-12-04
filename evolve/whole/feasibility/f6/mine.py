"""F6: mine typed sub-tree idioms from EnergyPlus function bodies.

Usage: uv run --no-project --with libclang==18.1.1 python evolve/whole/feasibility/f6/mine.py [--only N] [--jobs J]

For every function in evolve/whole/.build/skeleton_index.json whose body is reached (a .cc body in
its own unit; a header body in the unit with the same stem), every statement node and every
expression node is rendered as an idiom at depths 2, 3 and 4:
  - AST kind (+ operator spelling), canonical type kept (`EnergyPlus::` and `const` dropped);
  - identifiers become role tokens: param, local, global, field, statedata (a member of
    EnergyPlusData), enumc, fn (a repository function); names of std/ObjexxFCL/system functions
    and operators are kept, since they are library vocabulary a template keys on;
  - literals become typed holes (int:<type>, flt:<type>, str, bool);
  - a node at the depth limit becomes a hole E:<type>; a nested statement in a statement idiom
    becomes the hole S, so an idiom is one statement.
Writes .out/units/<stem>.json per unit (resumable) and nothing else; analyse.py aggregates.
"""
import hashlib, json, os, sys, time
from concurrent.futures import ProcessPoolExecutor, as_completed

EP = os.path.expanduser("~/github/EnergyPlus")
BUILD = os.path.join(EP, "build-full")
RESOURCE = "/usr/lib/llvm-18/lib/clang/18"
HERE = os.path.dirname(os.path.abspath(__file__))
SKEL = os.path.join(HERE, "..", "..", ".build", "skeleton_index.json")
OUT = os.path.join(HERE, ".out", "units")
DEPTHS = (2, 3, 4)

try:
    import clang.cindex as ci
except ImportError:
    os.execvp("uv", ["uv", "run", "--no-project", "--with", "libclang==18.1.1", "python", *sys.argv])

K = ci.CursorKind


def args_of(entry):
    a = entry.get("arguments") or entry["command"].split()
    out, skip = [], False
    for x in a[1:]:
        if skip:
            skip = False
            continue
        if x in ("-o", "-c", "-MF", "-MT", "-MQ"):
            skip = x != "-c"
            continue
        if x == entry["file"] or x.endswith((".cc", ".cpp", ".c", ".cxx")) and os.path.abspath(os.path.join(entry["directory"], x)) == entry["file"]:
            continue
        if x.startswith(("-fdiagnostics", "-Werror")) or x in ("-MD", "-MMD"):
            continue
        out.append(x)
    return out + ["-resource-dir", RESOURCE, "-Wno-everything"]


def ctype(t):
    s = t.get_canonical().spelling.replace("EnergyPlus::", "").replace("const ", "").replace("ObjexxFCL::", "")
    return s


STMT_LAST = {K.FOR_STMT, K.WHILE_STMT, K.CXX_FOR_RANGE_STMT, K.CASE_STMT, K.DEFAULT_STMT, K.LABEL_STMT, K.SWITCH_STMT}


def stmt_positions(c, kids):
    """Indices of children of c that sit in statement position."""
    k = c.kind
    if k == K.COMPOUND_STMT:
        return set(range(len(kids)))
    if k == K.IF_STMT:
        return set(range(1, len(kids)))
    if k in STMT_LAST:
        return {len(kids) - 1} if kids else set()
    if k == K.DO_STMT:
        return {0} if kids else set()
    if k == K.CXX_TRY_STMT:
        return set(range(len(kids)))
    if k == K.CXX_CATCH_STMT:
        return {len(kids) - 1} if kids else set()
    return set()


class Fn:
    def __init__(self, fc):
        self.fc = fc
        self.toks = None

    def op_of(self, c, kids):
        """Operator spelling of a binary/unary/compound-assign operator."""
        toks = [t for t in c.get_tokens()]
        if not toks:
            return "?"
        if c.kind == K.UNARY_OPERATOR:
            if kids and toks[0].extent.start.offset < kids[0].extent.start.offset:
                return toks[0].spelling
            return "post" + toks[-1].spelling
        if kids:
            end = kids[0].extent.end.offset
            for t in toks:
                if t.extent.start.offset >= end:
                    return t.spelling
        return "?"


def ref_role(d):
    """Role token of the declaration a reference names."""
    if d is None:
        return "?"
    k = d.kind
    if k == K.PARM_DECL:
        return "param"
    if k == K.VAR_DECL:
        p = d.semantic_parent
        if p is not None and p.kind in (K.FUNCTION_DECL, K.CXX_METHOD, K.CONSTRUCTOR, K.DESTRUCTOR, K.FUNCTION_TEMPLATE, K.LAMBDA_EXPR):
            return "local"
        if p is not None and p.kind in (K.STRUCT_DECL, K.CLASS_DECL):
            return "field"  # static member
        return "global"
    if k == K.FIELD_DECL:
        p = d.semantic_parent
        if p is not None and p.spelling == "EnergyPlusData":
            return "statedata"
        return "field"
    if k == K.ENUM_CONSTANT_DECL:
        return "enumc"
    if k in (K.FUNCTION_DECL, K.CXX_METHOD, K.FUNCTION_TEMPLATE, K.CONSTRUCTOR, K.CONVERSION_FUNCTION):
        f = d.location.file
        name = d.spelling
        if name.startswith("operator"):
            return name
        if f is not None and f.name.startswith(EP + "/src/EnergyPlus"):
            return "fn"
        return name  # std::, ObjexxFCL, libm: library vocabulary
    return k.name.lower()


def is_callee(x):
    """A child of a call that only names the function called (operator decay, plain callee)."""
    while x.kind == K.UNEXPOSED_EXPR:
        ks = list(x.get_children())
        if len(ks) != 1:
            break
        x = ks[0]
    if x.kind == K.DECL_REF_EXPR and x.referenced is not None and x.referenced.kind in (
            K.FUNCTION_DECL, K.CXX_METHOD, K.FUNCTION_TEMPLATE, K.CONSTRUCTOR, K.CONVERSION_FUNCTION):
        return True
    return x.kind == K.OVERLOADED_DECL_REF


def render(fn, c, depth, as_stmt, top):
    """Idiom string of c, `depth` levels deep."""
    k = c.kind
    kids = list(c.get_children())
    # pass-through wrappers
    if k == K.UNEXPOSED_EXPR and len(kids) == 1:
        inner = kids[0]
        if ctype(inner.type) == ctype(c.type) or not inner.kind.is_expression():
            return render(fn, inner, depth, as_stmt, top)
        if depth <= 0:
            return "E:" + ctype(c.type)
        return "conv<" + ctype(c.type) + ">(" + render(fn, inner, depth, False, False) + ")"
    if k == K.PAREN_EXPR and len(kids) == 1:
        return render(fn, kids[0], depth, as_stmt, top)
    if k == K.MEMBER_REF_EXPR and c.referenced is not None and c.referenced.kind in (
            K.CXX_METHOD, K.FUNCTION_TEMPLATE, K.CONVERSION_FUNCTION):
        # the callee of a method call: only its object counts, at the call's argument level
        return "".join(render(fn, x, depth, False, False) for x in kids[:1]) or "this"
    if not top and as_stmt and k != K.NULL_STMT:
        return "S"
    if k.is_expression() and not top and depth <= 0:
        return "E:" + ctype(c.type)
    if not k.is_expression() and not top and depth <= 0:
        return "S" if k.is_statement() else "D"
    if k == K.INTEGER_LITERAL:
        return "int:" + ctype(c.type)
    if k == K.FLOATING_LITERAL:
        return "flt:" + ctype(c.type)
    if k in (K.STRING_LITERAL, K.CHARACTER_LITERAL):
        return "str" if k == K.STRING_LITERAL else "chr"
    if k == K.CXX_BOOL_LITERAL_EXPR:
        return "bool"
    if k == K.CXX_NULL_PTR_LITERAL_EXPR:
        return "nullptr"
    if k == K.DECL_REF_EXPR:
        return ref_role(c.referenced) + ":" + ctype(c.type)
    if k == K.MEMBER_REF_EXPR:
        r = ref_role(c.referenced)
        if c.referenced is not None and c.referenced.kind in (K.CXX_METHOD, K.FUNCTION_TEMPLATE, K.CONVERSION_FUNCTION):
            return "".join(render(fn, x, depth, False, False) for x in kids[:1]) or "this"
        base = "".join(render(fn, x, depth - 1, False, False) for x in kids[:1])
        return f"({base}).{r}:{ctype(c.type)}" if kids else f"this.{r}:{ctype(c.type)}"
    if k == K.CALL_EXPR:
        r = ref_role(c.referenced)
        if r in ("?",) and c.spelling:
            r = c.spelling
        if r.startswith("constructor") or (c.referenced is not None and c.referenced.kind == K.CONSTRUCTOR):
            r = "ctor"
        args = [render(fn, x, depth - 1, False, False) for x in kids if not is_callee(x)]
        return f"call[{r}]:{ctype(c.type)}(" + ",".join(args) + ")"
    label = k.name.replace("_EXPR", "").replace("_STMT", "").lower()
    if k in (K.BINARY_OPERATOR, K.UNARY_OPERATOR, K.COMPOUND_ASSIGNMENT_OPERATOR):
        label = fn.op_of(c, kids)
    if k == K.VAR_DECL:
        label = "var"
    if k.is_expression():
        label += ":" + ctype(c.type)
    elif k == K.VAR_DECL:
        label += ":" + ctype(c.type)
        kids = [x for x in kids if x.kind.is_expression() or x.kind == K.INIT_LIST_EXPR]
    elif k in (K.TYPE_REF, K.NAMESPACE_REF, K.TEMPLATE_REF):
        return ""
    pos = stmt_positions(c, kids) if k.is_statement() else set()
    parts = []
    for i, x in enumerate(kids):
        if x.kind in (K.TYPE_REF, K.NAMESPACE_REF, K.TEMPLATE_REF):
            continue
        # a declaration statement and its variables are one level
        parts.append(render(fn, x, depth if k == K.DECL_STMT and x.kind == K.VAR_DECL else depth - 1, i in pos, False))
    return label + ("(" + ",".join(parts) + ")" if parts else "")


def h(s):
    return hashlib.blake2b(s.encode(), digest_size=8).hexdigest()


def example(c):
    try:
        s = " ".join(t.spelling for t in c.get_tokens())
    except Exception:
        s = ""
    return s[:200]


def mine_function(fc, examples):
    """Statement and expression idiom ids (per depth) of one function body."""
    fn = Fn(fc)
    stmts = {d: [] for d in DEPTHS}
    exprs = {d: [] for d in DEPTHS}
    body = None
    for k in fc.get_children():
        if k.kind == K.COMPOUND_STMT:
            body = k
    if body is None:
        return None

    def add(bucket, c, as_stmt):
        ex = None
        for d in DEPTHS:
            s = render(fn, c, d, as_stmt, True)
            i = h(s)
            bucket[d].append(i)
            if i not in examples:
                if ex is None:
                    ex = example(c)
                examples[i] = [s, ex]

    def walk(c, in_stmt_pos):
        k = c.kind
        kids = list(c.get_children())
        if k == K.LAMBDA_EXPR:
            return  # lambda bodies are counted as part of the expression only
        skip_wrapper = (k == K.UNEXPOSED_EXPR and len(kids) == 1) or (k == K.PAREN_EXPR and len(kids) == 1)
        if in_stmt_pos and k not in (K.COMPOUND_STMT, K.NULL_STMT):
            add(stmts, c, True)
        callee = is_callee(c) or (k == K.MEMBER_REF_EXPR and c.referenced is not None and c.referenced.kind in (
            K.CXX_METHOD, K.FUNCTION_TEMPLATE, K.CONVERSION_FUNCTION))
        if k.is_expression() and not skip_wrapper and not callee:
            add(exprs, c, False)
        pos = stmt_positions(c, kids) if k.is_statement() else set()
        for i, x in enumerate(kids):
            walk(x, (i in pos) or (in_stmt_pos and skip_wrapper))

    for x in body.get_children():
        walk(x, True)
    return {"stmts": stmts, "exprs": exprs}


def parse_unit(entry, wanted):
    """wanted: {usr: body_file} to mine in this unit."""
    t0 = time.time()
    idx = ci.Index.create()
    try:
        tu = idx.parse(entry["file"], args=args_of(entry))
    except ci.TranslationUnitLoadError as e:
        return {"file": entry["file"], "error": str(e), "functions": {}, "examples": {}}
    errors = [str(d) for d in tu.diagnostics if d.severity >= ci.Diagnostic.Error][:5]
    funcs, examples = {}, {}
    FUN = (K.FUNCTION_DECL, K.CXX_METHOD, K.CONSTRUCTOR, K.DESTRUCTOR, K.FUNCTION_TEMPLATE, K.CONVERSION_FUNCTION)

    def visit(c):
        for k in c.get_children():
            f = k.location.file
            if f is None or not f.name.startswith(EP + "/src/"):
                if k.kind in (K.NAMESPACE, K.LINKAGE_SPEC, K.UNEXPOSED_DECL):
                    visit(k)
                continue
            if k.kind in (K.NAMESPACE, K.LINKAGE_SPEC, K.UNEXPOSED_DECL, K.STRUCT_DECL, K.CLASS_DECL, K.CLASS_TEMPLATE):
                visit(k)
            elif k.kind in FUN and k.is_definition():
                usr = k.get_usr()
                if usr in wanted and usr not in funcs and os.path.relpath(f.name, EP) == wanted[usr]:
                    r = mine_function(k, examples)
                    if r is not None:
                        r["loc"] = f"{os.path.relpath(f.name, EP)}:{k.extent.start.line}"
                        funcs[usr] = r
    visit(tu.cursor)
    return {"file": entry["file"], "errors": errors, "seconds": round(time.time() - t0, 1),
            "functions": funcs, "examples": examples}


def run_one(entry, wanted, dest):
    r = parse_unit(entry, wanted)
    json.dump(r, open(dest + ".tmp", "w"))
    os.replace(dest + ".tmp", dest)
    return entry["file"], len(r["functions"]), r.get("seconds")


def main():
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    jobs = int(sys.argv[sys.argv.index("--jobs") + 1]) if "--jobs" in sys.argv else 8
    jobs = min(jobs, 8)
    skel = json.load(open(SKEL))["functions"]
    cc = json.load(open(os.path.join(BUILD, "compile_commands.json")))
    seen, units = set(), []
    for e in cc:
        if "/src/EnergyPlus/" in e["file"] and e["file"].endswith(".cc") and e["file"] not in seen:
            seen.add(e["file"])
            units.append(e)
    by_stem = {}
    for e in units:
        by_stem.setdefault(os.path.splitext(os.path.relpath(e["file"], EP))[0], e["file"])
    plan = {}  # unit file -> {usr: body file}
    unassigned = 0
    for v in skel.values():
        b = v.get("body")
        if not b:
            continue
        absf = os.path.join(EP, b["file"])
        if absf in seen:
            unit = absf
        else:
            unit = by_stem.get(os.path.splitext(b["file"])[0])
        if unit is None:
            unassigned += 1
            continue
        plan.setdefault(unit, {})[v["usr"]] = b["file"]
    work = [e for e in units if e["file"] in plan]
    work = work[:only] if only else work
    print(f"{len(work)} units, {sum(len(plan[e['file']]) for e in work)} bodies planned, {unassigned} header bodies with no same-stem unit", flush=True)
    os.makedirs(OUT, exist_ok=True)
    t0 = time.time()
    with ProcessPoolExecutor(jobs) as ex:
        futs = []
        for e in work:
            dest = os.path.join(OUT, os.path.relpath(e["file"], EP).replace("/", "__") + ".json")
            if os.path.exists(dest):
                continue
            futs.append(ex.submit(run_one, e, plan[e["file"]], dest))
        for i, f in enumerate(as_completed(futs), 1):
            path, n, s = f.result()
            if i % 20 == 0:
                print(f"{i}/{len(futs)} units, {time.time() - t0:.0f} s", flush=True)
    json.dump({"units": len(work), "unassigned_header_bodies": unassigned}, open(os.path.join(HERE, ".out", "plan.json"), "w"))
    print(f"done in {time.time() - t0:.0f} s")


if __name__ == "__main__":
    main()
