"""The C++ type model of EnergyPlus: every record, enum, typedef, global and function that its
translation units declare, deduplicated across units by USR.

Usage: uv run --no-project --with libclang==18.1.1 python evolve/whole/typemodel.py [--only N] [--jobs J]

Reads ~/github/EnergyPlus/build-full/compile_commands.json, parses every translation unit under
src/EnergyPlus with its own flags, and writes evolve/whole/.build/typemodel.json:
  {"records": {usr: {...}}, "enums": {...}, "typedefs": {...}, "globals": {...}, "functions": {...},
   "units": {path: {"seconds": s, "errors": [..]}}}
Only declarations located in the repository (src/ and third_party/) are kept; system and standard
library declarations are referred to by type spelling only.
"""
import json, os, re, sys, time
from concurrent.futures import ProcessPoolExecutor, as_completed

EP = os.path.expanduser("~/github/EnergyPlus")
BUILD = os.path.join(EP, "build-full")
RESOURCE = "/usr/lib/llvm-18/lib/clang/18"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build")

try:
    import clang.cindex as ci
except ImportError:
    os.execvp("uv", ["uv", "run", "--no-project", "--with", "libclang==18.1.1", "python", *sys.argv])


def args_of(entry):
    """The unit's compiler flags, cleaned for libclang (no output, no the source itself)."""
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


def ours(cursor):
    f = cursor.location.file
    return f is not None and f.name.startswith(EP + "/") and "/build" not in f.name[len(EP):len(EP) + 12]


def qual(c):
    parts = []
    while c is not None and c.kind != ci.CursorKind.TRANSLATION_UNIT:
        if c.spelling:
            parts.append(c.spelling)
        c = c.semantic_parent
    return "::".join(reversed(parts))


def tinfo(t):
    return {"spelling": t.spelling, "canonical": t.get_canonical().spelling}


def init_text(c):
    """The C++ text after `=` (or of a brace/paren initialiser) in a declaration, from its tokens."""
    toks = [t.spelling for t in c.get_tokens()]
    if "=" in toks:
        return " ".join(toks[toks.index("=") + 1:]).rstrip(" ;")
    for i, t in enumerate(toks):
        if t in ("{", "(") and i > 0 and toks[i - 1] == c.spelling:
            return " ".join(toks[i:]).rstrip(" ;")
    return None


def loc(c):
    return {"file": os.path.relpath(c.location.file.name, EP), "line": c.location.line}


REC = {ci.CursorKind.STRUCT_DECL, ci.CursorKind.CLASS_DECL, ci.CursorKind.CLASS_TEMPLATE, ci.CursorKind.UNION_DECL}
FUN = {ci.CursorKind.FUNCTION_DECL, ci.CursorKind.CXX_METHOD, ci.CursorKind.CONSTRUCTOR, ci.CursorKind.DESTRUCTOR,
       ci.CursorKind.FUNCTION_TEMPLATE, ci.CursorKind.CONVERSION_FUNCTION}


def parse_unit(entry):
    t0 = time.time()
    idx = ci.Index.create()
    try:
        tu = idx.parse(entry["file"], args=args_of(entry),
                       options=ci.TranslationUnit.PARSE_SKIP_FUNCTION_BODIES * 0)
    except ci.TranslationUnitLoadError as e:
        return entry["file"], {"seconds": time.time() - t0, "errors": [str(e)]}, {}
    errors = [str(d) for d in tu.diagnostics if d.severity >= ci.Diagnostic.Error][:20]
    found = {"records": {}, "enums": {}, "typedefs": {}, "globals": {}, "functions": {}}

    def visit(c):
        for k in c.get_children():
            if k.kind in (ci.CursorKind.NAMESPACE, ci.CursorKind.LINKAGE_SPEC, ci.CursorKind.UNEXPOSED_DECL):
                if ours(k) or k.kind != ci.CursorKind.NAMESPACE or k.spelling in ("EnergyPlus", "ObjexxFCL") or True:
                    visit(k)
                continue
            if not ours(k):
                continue
            usr = k.get_usr()
            if k.kind in REC and k.is_definition():
                bases, fields, methods = [], [], []
                for m in k.get_children():
                    if m.kind == ci.CursorKind.CXX_BASE_SPECIFIER:
                        bases.append({"type": m.type.spelling, "usr": (m.type.get_declaration().get_usr() or ""),
                                      "virtual": any(t.spelling == "virtual" for t in m.get_tokens()),
                                      "access": m.access_specifier.name})
                    elif m.kind == ci.CursorKind.FIELD_DECL:
                        fields.append({"name": m.spelling, **tinfo(m.type), "access": m.access_specifier.name,
                                       "init": init_text(m)})
                    elif m.kind in FUN:
                        methods.append(m.get_usr())
                found["records"][usr] = {"name": qual(k), "kind": k.kind.name, **loc(k), "bases": bases,
                                         "fields": fields, "methods": methods,
                                         "abstract": k.is_abstract_record(), "size": k.type.get_size()}
                visit(k)
            elif k.kind == ci.CursorKind.ENUM_DECL and k.is_definition():
                found["enums"][usr] = {"name": qual(k), **loc(k), "scoped": k.is_scoped_enum(),
                                       "underlying": k.enum_type.spelling,
                                       "values": [[e.spelling, e.enum_value] for e in k.get_children()
                                                  if e.kind == ci.CursorKind.ENUM_CONSTANT_DECL]}
            elif k.kind in (ci.CursorKind.TYPEDEF_DECL, ci.CursorKind.TYPE_ALIAS_DECL):
                found["typedefs"][usr] = {"name": qual(k), **loc(k), **tinfo(k.underlying_typedef_type)}
            elif k.kind == ci.CursorKind.VAR_DECL and k.semantic_parent.kind in (ci.CursorKind.NAMESPACE, ci.CursorKind.TRANSLATION_UNIT):
                found["globals"][usr] = {"name": qual(k), **loc(k), **tinfo(k.type),
                                         "const": k.type.is_const_qualified(), "definition": k.is_definition(),
                                         "init": init_text(k) if k.is_definition() else None}
            elif k.kind in FUN:
                d = found["functions"].get(usr)
                rec = {"name": qual(k), "kind": k.kind.name, **loc(k),
                       "params": [{"name": p.spelling, **tinfo(p.type), "default": init_text(p)} for p in k.get_arguments()],
                       "result": tinfo(k.result_type),
                       "static": k.is_static_method() if k.kind == ci.CursorKind.CXX_METHOD else None,
                       "const": k.is_const_method() if k.kind == ci.CursorKind.CXX_METHOD else None,
                       "virtual": k.is_virtual_method() if k.kind == ci.CursorKind.CXX_METHOD else None,
                       "pure": k.is_pure_virtual_method() if k.kind == ci.CursorKind.CXX_METHOD else None,
                       "definition": k.is_definition()}
                if k.is_definition():
                    rec["body"] = {"file": rec["file"], "start": k.extent.start.line, "end": k.extent.end.line}
                if d is None or (k.is_definition() and not d.get("definition")):
                    found["functions"][usr] = rec
    visit(tu.cursor)
    return entry["file"], {"seconds": round(time.time() - t0, 1), "errors": errors}, found


def main():
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    jobs = int(sys.argv[sys.argv.index("--jobs") + 1]) if "--jobs" in sys.argv else 16
    cc = json.load(open(os.path.join(BUILD, "compile_commands.json")))
    units = [e for e in cc if "/src/EnergyPlus/" in e["file"] and e["file"].endswith(".cc")]
    seen, uniq = set(), []
    for e in units:  # a file compiled into two targets is parsed once
        if e["file"] not in seen:
            seen.add(e["file"])
            uniq.append(e)
    uniq = uniq[:only] if only else uniq
    model = {"records": {}, "enums": {}, "typedefs": {}, "globals": {}, "functions": {}, "units": {}}
    t0 = time.time()
    with ProcessPoolExecutor(jobs) as ex:
        futs = [ex.submit(parse_unit, e) for e in uniq]
        for i, f in enumerate(as_completed(futs), 1):
            path, info, found = f.result()
            model["units"][os.path.relpath(path, EP)] = info
            for kind, items in found.items():
                for usr, v in items.items():
                    old = model[kind].get(usr)
                    if old is None or (v.get("definition") and not old.get("definition")):
                        model[kind][usr] = v
            if i % 25 == 0:
                print(f"{i}/{len(uniq)} units, {time.time() - t0:.0f} s", flush=True)
    os.makedirs(OUT, exist_ok=True)
    json.dump(model, open(os.path.join(OUT, "typemodel.json"), "w"), indent=0)
    bad = {u: v["errors"][:2] for u, v in model["units"].items() if v["errors"]}
    print(f"units {len(model['units'])} ({len(bad)} with errors), records {len(model['records'])}, enums {len(model['enums'])}, "
          f"typedefs {len(model['typedefs'])}, globals {len(model['globals'])}, functions {len(model['functions'])} "
          f"({sum(1 for f in model['functions'].values() if f.get('definition'))} defined), {time.time() - t0:.0f} s")
    for u, e in list(bad.items())[:5]:
        print("  error in", u, e)


if __name__ == "__main__":
    main()
