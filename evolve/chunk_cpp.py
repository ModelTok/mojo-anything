"""Chunk a C++ code base for a swarm of porting agents, from clang's syntax tree (libclang).

Every definition under --src becomes a chunk: function (free functions, methods, constructors,
templates, in-class bodies included), type (struct/class/union, without the bodies of its methods
or nested types, which are chunks of their own), enum, variable (namespace-level or static data,
constant tables included), alias (typedef/using) and macro. Sizes are tokens counted as the
harness counts them: characters / 3.5, comments removed (`tokens`), and with comments (`raw`).

For each function: the functions it calls (clang-resolved, through overloads and templates) and the
fields of module state structs (those deriving from BaseGlobalStruct) it touches.

A function over --limit tokens is not refactored. It is cut at statement boundaries of its own
syntax tree into parts of at most --limit: consecutive top-level statements of the body, packed
greedily; a single statement over the limit (a long if/for/while/switch) is cut inside, between
its own statements, and each part records the enclosing headers (`for (...) {`, `case X:`) and
the local variables in scope at its first statement, with their types. Parts are text ranges of
the original: concatenated in order, their ports make the whole function again.

Run in WSL, after a CMake configure with -DCMAKE_EXPORT_COMPILE_COMMANDS=ON (no build needed):
  uv run --no-project --with libclang==18.1.1 python evolve/chunk_cpp.py \
      --compdb ~/build/ep-chunk --src ~/github/EnergyPlus/src/EnergyPlus --out evolve/chunks/energyplus.json
"""
import argparse, collections, json, os, re, sys, time
from multiprocessing import Pool

import clang.cindex as ci

K = ci.CursorKind
FUNC_KINDS = {K.FUNCTION_DECL, K.CXX_METHOD, K.CONSTRUCTOR, K.DESTRUCTOR, K.FUNCTION_TEMPLATE, K.CONVERSION_FUNCTION}
TYPE_KINDS = {K.STRUCT_DECL, K.CLASS_DECL, K.UNION_DECL, K.CLASS_TEMPLATE, K.CLASS_TEMPLATE_PARTIAL_SPECIALIZATION}
ALIAS_KINDS = {K.TYPEDEF_DECL, K.TYPE_ALIAS_DECL, K.TYPE_ALIAS_TEMPLATE_DECL}
SCOPE_KINDS = {K.NAMESPACE, K.TRANSLATION_UNIT, K.LINKAGE_SPEC, K.UNEXPOSED_DECL}
BLOCKS = {K.COMPOUND_STMT}
RESOURCE = "/usr/lib/llvm-18/lib/clang/18"
COMMENT = re.compile(r"//[^\n]*|/\*.*?\*/", re.S)

O = None  # options, set in each worker


def tok(text):
    return round(len(COMMENT.sub("", text)) / 3.5)


def raw(text):
    return round(len(text) / 3.5)


class Src:
    """File text cache with offsets, per worker."""
    def __init__(self):
        self.cache = {}

    def cut(self, path, a, b):
        """Text between two of clang's offsets, which count bytes, not characters: slicing decoded
        text with them shifted every span after a non-ASCII character (a degree sign in a comment)."""
        if path not in self.cache:
            self.cache[path] = open(path, "rb").read()
        return self.cache[path][a:b].decode("utf-8", "replace")

    def span(self, ext):
        return self.cut(ext.start.file.name, ext.start.offset, ext.end.offset)


def under_src(cur):
    loc = cur.location
    return loc.file is not None and os.path.realpath(loc.file.name).startswith(O.src)


def qual(cur):
    parts = []
    c = cur
    while c is not None and c.kind != K.TRANSLATION_UNIT:
        if c.spelling:
            parts.append(c.spelling)
        c = c.semantic_parent
    return "::".join(reversed(parts))


def is_state_struct(decl):
    if decl is None or decl.kind not in TYPE_KINDS:
        return False
    for b in decl.get_children():
        if b.kind == K.CXX_BASE_SPECIFIER and "BaseGlobalStruct" in b.type.spelling:
            return True
    return False


def body_of(fn):
    for c in fn.get_children():
        if c.kind == K.COMPOUND_STMT:
            return c
    return None


def uses(fn):
    """Resolved callees and touched module state fields of a function body."""
    calls, fields = set(), set()
    state_cache = {}
    for c in fn.walk_preorder():
        if c.kind == K.CALL_EXPR:
            r = c.referenced
            if r is not None and r.kind in FUNC_KINDS:
                calls.add(qual(r))
        elif c.kind == K.MEMBER_REF_EXPR:
            r = c.referenced
            if r is not None and r.kind == K.FIELD_DECL:
                p = r.semantic_parent
                key = p.hash if p is not None else None
                if key not in state_cache:
                    state_cache[key] = is_state_struct(p)
                if state_cache[key]:
                    fields.add(f"{p.spelling}::{r.spelling}")
    return sorted(calls), sorted(fields)


def locals_before(stmts, upto, extra):
    """Variables declared by statements before index upto, plus extra, as (name, type)."""
    out = list(extra)
    for s in stmts[:upto]:
        if s.kind == K.DECL_STMT:
            for d in s.get_children():
                if d.kind == K.VAR_DECL:
                    out.append((d.spelling, d.type.spelling))
    return out


def blocks_of(stmt):
    """Every brace block of a statement, in order, with the variables its header declares: the
    then and else blocks of an if, an else-if chain (a nested if), a loop body, a switch body.
    Text between blocks (`} else if (x) {`) becomes the next block's header."""
    out = []
    for k in stmt.get_children():
        if k.kind == K.COMPOUND_STMT:
            out.append(k)
        elif k.kind == K.IF_STMT:
            out += blocks_of(k)
    return out


def header_vars(stmt):
    v = []
    for k in stmt.get_children():
        if k.kind == K.DECL_STMT:
            v += [(d.spelling, d.type.spelling) for d in k.get_children() if d.kind == K.VAR_DECL]
        elif k.kind == K.VAR_DECL:
            v.append((k.spelling, k.type.spelling))
    return v


def cut(src, stmts, scope, enclosing, level, parts):
    """Pack statements (cursors) into parts of at most O.limit tokens; recurse into one over it."""
    cur = []
    def flush():
        if cur:
            a, b = cur[0], cur[-1]
            text = src.cut(a.extent.start.file.name, a.extent.start.offset, b.extent.end.offset)
            parts.append(dict(lines=[a.extent.start.line, b.extent.end.line], tokens=tok(text), raw=raw(text),
                              enclosing=list(enclosing), in_scope=[f"{n}: {t}" for n, t in locals_before(stmts, stmts.index(a), scope)],
                              case=last_case(stmts, stmts.index(a))))
            cur.clear()
    size = 0
    for s in stmts:
        t = tok(src.span(s.extent))
        if t > O.limit and level < 8:
            flush(); size = 0
            blocks = blocks_of(s)
            if blocks:
                path = s.extent.start.file.name
                inner_scope = locals_before(stmts, stmts.index(s), scope) + header_vars(s)
                prev = s.extent.start.offset
                for b in blocks:
                    head = src.cut(path, prev, b.extent.start.offset + 1)
                    cut(src, list(b.get_children()), inner_scope, enclosing + [" ".join(head.split())[:240]], level + 1, parts)
                    prev = b.extent.end.offset - 1   # the next header starts at this block's closing brace
                continue
            cur.append(s); flush(); continue   # one statement that cannot be cut: a part of its own
        if cur and size + t > O.limit:
            flush(); size = 0
        cur.append(s); size += t
    flush()


def last_case(stmts, upto):
    for s in reversed(stmts[:upto + 1]):
        if s.kind in (K.CASE_STMT, K.DEFAULT_STMT):
            src = s.extent
            return f"line {src.start.line}"
    return None


def type_tokens(src, cur):
    """A type's own text: its extent minus nested method bodies and nested types (chunks of their own)."""
    whole = src.span(cur.extent)
    t, r = tok(whole), raw(whole)
    for c in cur.get_children():
        if (c.kind in FUNC_KINDS and c.is_definition()) or (c.kind in TYPE_KINDS and c.is_definition()) or c.kind == K.ENUM_DECL:
            piece = src.span(c.extent)
            t -= tok(piece); r -= raw(piece)
    return max(t, 0), max(r, 0)


def visit(cur, src, out):
    for c in cur.get_children():
        if c.location.file is None or not under_src(c):
            continue
        key = (os.path.realpath(c.location.file.name), c.extent.start.offset, c.kind.name)
        k = c.kind
        rec = None
        if k in FUNC_KINDS and c.is_definition() and body_of(c) is not None:
            text = src.span(c.extent)
            calls, fields = uses(c)
            rec = dict(kind="function", name=qual(c), tokens=tok(text), raw=raw(text), calls=calls, state_fields=fields)
            if rec["tokens"] > O.limit:
                parts = []
                params = [(a.spelling, a.type.spelling) for a in c.get_arguments() or []]
                head = src.cut(c.extent.start.file.name, c.extent.start.offset, body_of(c).extent.start.offset + 1)
                body = body_of(c)
                cut(src, list(body.get_children()), params, [" ".join(head.split())[:240]], 0, parts)
                rec["parts"] = parts
                # Coverage: every code line of the body is in a part or a header (braces, else, case).
                lines = COMMENT.sub(lambda m: "\n" * m.group(0).count("\n"), src.span(body.extent)).split("\n")
                first = body.extent.start.line
                inside = set()
                for p in parts:
                    inside.update(range(p["lines"][0], p["lines"][1] + 1))
                missing = [first + i for i, ln in enumerate(lines)
                           if first + i not in inside and ln.strip() and not re.fullmatch(r"[{}\s;]*|\}?\s*else\b.*\{?|.*\)\s*\{|(case\b|default\b).*:", ln.strip())]
                rec["uncovered_lines"] = len(missing)
                rec["uncovered"] = [f"{n}: {lines[n - first].strip()[:100]}" for n in missing[:12]]
        elif k in TYPE_KINDS and c.is_definition():
            t, r = type_tokens(src, c)
            rec = dict(kind="type", name=qual(c), tokens=t, raw=r, state_struct=is_state_struct(c))
            visit(c, src, out)
        elif k == K.ENUM_DECL and c.is_definition():
            text = src.span(c.extent)
            rec = dict(kind="enum", name=qual(c), tokens=tok(text), raw=raw(text))
        elif k == K.VAR_DECL and c.semantic_parent is not None and (c.semantic_parent.kind in SCOPE_KINDS or c.semantic_parent.kind in TYPE_KINDS):
            text = src.span(c.extent)
            rec = dict(kind="variable", name=qual(c), tokens=tok(text), raw=raw(text), const=c.type.is_const_qualified())
        elif k in ALIAS_KINDS and c.semantic_parent is not None and c.semantic_parent.kind in SCOPE_KINDS:
            text = src.span(c.extent)
            rec = dict(kind="alias", name=qual(c), tokens=tok(text), raw=raw(text))
        elif k == K.MACRO_DEFINITION:
            text = src.span(c.extent)
            rec = dict(kind="macro", name=c.spelling, tokens=max(tok(text), 1), raw=max(raw(text), 1))
        elif k in (K.NAMESPACE, K.LINKAGE_SPEC, K.UNEXPOSED_DECL):
            visit(c, src, out)
        if rec is not None and key not in out:
            rec.update(file=os.path.relpath(key[0], O.src), lines=[c.extent.start.line, c.extent.end.line])
            out[key] = rec


def init(opts):
    global O
    O = opts
    ci.Config.set_compatibility_check(False)


def work(entry):
    path, args = entry
    t0 = time.time()
    index = ci.Index.create()
    opts = ci.TranslationUnit.PARSE_DETAILED_PROCESSING_RECORD
    try:
        tu = index.parse(path, args=args, options=opts)
    except ci.TranslationUnitLoadError as e:
        return path, {}, [f"load error: {e}"], time.time() - t0
    errs = [str(d) for d in tu.diagnostics if d.severity >= ci.Diagnostic.Error][:5]
    out = {}
    visit(tu.cursor, Src(), out)
    return path, out, errs, time.time() - t0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--compdb", required=True)
    ap.add_argument("--src", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--limit", type=int, default=8000)
    ap.add_argument("--jobs", type=int, default=os.cpu_count())
    ap.add_argument("--only", help="comma-separated file names to parse (a quick check)")
    o = ap.parse_args()
    o.src = os.path.realpath(os.path.expanduser(o.src))
    db = json.load(open(os.path.join(os.path.expanduser(o.compdb), "compile_commands.json")))
    entries = []
    for e in db:
        f = os.path.realpath(os.path.join(e["directory"], e["file"]))
        if not f.startswith(o.src) or (o.only and os.path.basename(f) not in o.only.split(",")):
            continue
        argv = e.get("arguments") or e["command"].split()
        args, skip = [], False
        for a in argv[1:]:
            if skip:
                skip = False; continue
            if a in ("-o", "-c"):
                skip = a == "-o"; continue
            if os.path.realpath(os.path.join(e["directory"], a)) == f:
                continue
            args.append(a if not a.startswith("-I") or os.path.isabs(a[2:]) else "-I" + os.path.join(e["directory"], a[2:]))
        entries.append((f, args + ["-resource-dir", RESOURCE, "-Wno-everything"]))
    print(f"{len(entries)} translation units, {o.jobs} jobs", flush=True)
    chunks, errors, t0 = {}, {}, time.time()
    with Pool(o.jobs, initializer=init, initargs=(o,)) as pool:
        for n, (path, out, errs, took) in enumerate(pool.imap_unordered(work, entries), 1):
            for k, v in out.items():
                chunks.setdefault(k, v)
            if errs:
                errors[os.path.relpath(path, o.src)] = errs
            if n % 20 == 0 or n == len(entries):
                print(f"  {n}/{len(entries)} parsed, {len(chunks)} chunks, {time.time() - t0:.0f} s", flush=True)
    recs = sorted(chunks.values(), key=lambda r: (r["file"], r["lines"][0]))
    for i, r in enumerate(recs):
        r["id"] = i
    os.makedirs(os.path.dirname(os.path.abspath(o.out)), exist_ok=True)
    json.dump(dict(src=o.src, limit=o.limit, units_parsed=len(entries), parse_errors=errors, chunks=recs),
              open(o.out, "w"), indent=1)
    by = collections.Counter(r["kind"] for r in recs)
    print(json.dumps(dict(chunks=len(recs), by_kind=by, files_with_errors=len(errors),
                          split_functions=sum(1 for r in recs if "parts" in r))), flush=True)


if __name__ == "__main__":
    main()
