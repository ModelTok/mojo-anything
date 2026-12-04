"""Index every name declared in a C++ code base, from clang's syntax tree (libclang): the basis for
renaming identifiers to neutral placeholders before a model sees a chunk.

Each declaration under --src is keyed by its clang USR, which tells apart same-spelled names in
different scopes (two locals called `i` in two functions are two entries) and joins one name across
files (a function declared in a header and defined in a .cc is one entry). For each: kind, spelling,
qualified owner, where it is declared, and how many times it is referenced under --src.

Kinds: function (free), method, constructor/destructor, class/struct/union, enum, enumerator,
field, global variable, static member, local variable, parameter, namespace, alias (typedef/using),
template parameter, macro, label.

Run in WSL (same compile database as chunk_cpp.py):
  uv run --no-project --with libclang==18.1.1 python evolve/name_index.py \
      --compdb ~/build/ep-chunk --src ~/github/EnergyPlus/src/EnergyPlus --out evolve/chunks/energyplus_names.json
"""
import argparse, collections, json, os, sys, time
from multiprocessing import Pool

import clang.cindex as ci

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from chunk_cpp import RESOURCE  # noqa: E402

K = ci.CursorKind
SRC = None


def kind_of(c):
    k = c.kind
    p = c.semantic_parent
    pk = p.kind if p is not None else None
    if k in (K.FUNCTION_DECL, K.FUNCTION_TEMPLATE) and pk not in (K.STRUCT_DECL, K.CLASS_DECL, K.CLASS_TEMPLATE, K.UNION_DECL):
        return "function"
    if k in (K.CXX_METHOD, K.FUNCTION_TEMPLATE, K.CONVERSION_FUNCTION):
        return "method"
    if k in (K.CONSTRUCTOR, K.DESTRUCTOR):
        return "constructor/destructor"
    if k in (K.STRUCT_DECL, K.CLASS_DECL, K.UNION_DECL, K.CLASS_TEMPLATE, K.CLASS_TEMPLATE_PARTIAL_SPECIALIZATION):
        return "class/struct"
    if k == K.ENUM_DECL:
        return "enum"
    if k == K.ENUM_CONSTANT_DECL:
        return "enumerator"
    if k == K.FIELD_DECL:
        return "field"
    if k == K.VAR_DECL:
        if pk in (K.NAMESPACE, K.TRANSLATION_UNIT, K.LINKAGE_SPEC):
            return "global variable"
        if pk in (K.STRUCT_DECL, K.CLASS_DECL, K.CLASS_TEMPLATE, K.UNION_DECL):
            return "static member"
        return "local variable"
    if k == K.PARM_DECL:
        return "parameter"
    if k == K.NAMESPACE:
        return "namespace"
    if k in (K.TYPEDEF_DECL, K.TYPE_ALIAS_DECL, K.TYPE_ALIAS_TEMPLATE_DECL):
        return "alias"
    if k in (K.TEMPLATE_TYPE_PARAMETER, K.TEMPLATE_NON_TYPE_PARAMETER, K.TEMPLATE_TEMPLATE_PARAMETER):
        return "template parameter"
    if k == K.MACRO_DEFINITION:
        return "macro"
    if k == K.LABEL_STMT:
        return "label"
    return None


REFS = {K.DECL_REF_EXPR, K.MEMBER_REF_EXPR, K.MEMBER_REF, K.TYPE_REF, K.TEMPLATE_REF, K.NAMESPACE_REF,
        K.OVERLOADED_DECL_REF, K.VARIABLE_REF, K.LABEL_REF, K.MACRO_INSTANTIATION, K.CALL_EXPR}


def mine(loc):
    return loc.file is not None and os.path.realpath(loc.file.name).startswith(SRC)


def init(src):
    global SRC
    SRC = src
    ci.Config.set_compatibility_check(False)


def work(entry):
    path, args = entry
    idx = ci.Index.create()
    tu = idx.parse(path, args=args, options=ci.TranslationUnit.PARSE_DETAILED_PROCESSING_RECORD)
    # A header is parsed again in every unit that includes it, so a reference in a header is kept
    # as (usr, file, offset) and counted once after merging; one in the unit's own file is counted.
    decls, refs, header_refs = {}, collections.Counter(), set()
    main_file = os.path.realpath(path)
    for c in tu.cursor.walk_preorder():
        loc = c.location
        if not mine(loc):
            continue
        if c.kind in REFS:
            r = c.referenced
            if r is not None and r.get_usr():
                f = os.path.realpath(loc.file.name)
                if f == main_file:
                    refs[r.get_usr()] += 1
                else:
                    header_refs.add((r.get_usr(), f, loc.offset))
            continue
        kd = kind_of(c)
        if kd is None or not c.spelling:
            continue
        usr = c.get_usr() or f"{os.path.realpath(loc.file.name)}:{loc.line}:{loc.column}:{c.spelling}"
        if usr not in decls:
            p = c.semantic_parent
            decls[usr] = dict(name=c.spelling, kind=kd, owner=p.spelling if p is not None and p.kind != K.TRANSLATION_UNIT else "",
                              file=os.path.relpath(os.path.realpath(loc.file.name), SRC), line=loc.line)
    return decls, refs, header_refs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--compdb", required=True)
    ap.add_argument("--src", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--jobs", type=int, default=8)
    o = ap.parse_args()
    src = os.path.realpath(os.path.expanduser(o.src))
    db =json.load(open(os.path.join(os.path.expanduser(o.compdb), "compile_commands.json")))
    entries = []
    for e in db:
        f = os.path.realpath(os.path.join(e["directory"], e["file"]))
        if not f.startswith(src):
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
    decls, refs, hrefs, t0 = {}, collections.Counter(), set(), time.time()
    with Pool(o.jobs, initializer=init, initargs=(src,)) as pool:
        for n, (d, r, h) in enumerate(pool.imap_unordered(work, entries), 1):
            for k, v in d.items():
                decls.setdefault(k, v)
            refs.update(r)
            hrefs |= h
            if n % 40 == 0 or n == len(entries):
                print(f"  {n}/{len(entries)} parsed, {len(decls)} names, {time.time() - t0:.0f} s", flush=True)
    for usr, _, _ in hrefs:
        refs[usr] += 1
    for usr, v in decls.items():
        v["refs"] = refs.get(usr, 0)
    by_kind = collections.Counter(v["kind"] for v in decls.values())
    spellings = collections.defaultdict(set)
    for v in decls.values():
        spellings[v["kind"]].add(v["name"])
    summary = {k: dict(declared=by_kind[k], distinct_spellings=len(spellings[k])) for k in sorted(by_kind, key=lambda k: -by_kind[k])}
    os.makedirs(os.path.dirname(os.path.abspath(o.out)), exist_ok=True)
    json.dump(dict(src=src, summary=summary, total=len(decls),
                   distinct_spellings=len({v["name"] for v in decls.values()}),
                   names=sorted(decls.values(), key=lambda v: (v["kind"], v["file"], v["line"]))), open(o.out, "w"), indent=0)
    print(json.dumps(dict(total=len(decls), distinct_spellings=len({v["name"] for v in decls.values()}), summary=summary)))


if __name__ == "__main__":
    main()
