"""Exact body extents of every skeleton function, for the recorder's source rewrite.

Usage: python evolve/whole/recorder/bodies.py [--jobs J]   (re-execs under uv with libclang 18.1.1)

Parses every src/EnergyPlus unit of ~/github/EnergyPlus/build-full/compile_commands.json (as
typemodel.py does) and writes evolve/whole/.build/rec/bodies.json:
  {F-id: {"file": rel path, "open": byte offset of the body's "{", "close": offset of its "}",
          "try": bool (function-try-block), "constexpr": bool, "variadic": bool,
          "result": {"spelling", "canonical"}, "params": [{"name", "canonical", "spelling"}],
          "method": bool, "static": bool, "const": bool, "owner": usr | null, "kind": cursor kind,
          "template": bool}}
"""
import json, os, sys, time
from concurrent.futures import ProcessPoolExecutor, as_completed

HERE = os.path.dirname(os.path.abspath(__file__))
WHOLE = os.path.dirname(HERE)
sys.path.insert(0, WHOLE)
try:
    import clang.cindex as ci
except ImportError:
    os.execvp("uv", ["uv", "run", "--no-project", "--with", "libclang==18.1.1", "python", *sys.argv])

import typemodel as tm  # noqa: E402

EP = tm.EP
OUT = os.path.join(WHOLE, ".build", "rec")
FUN = {ci.CursorKind.FUNCTION_DECL, ci.CursorKind.CXX_METHOD, ci.CursorKind.CONSTRUCTOR,
       ci.CursorKind.DESTRUCTOR, ci.CursorKind.CONVERSION_FUNCTION}
USR2F = {}


def init(usr2f):
    global USR2F
    USR2F = usr2f


def parse_unit(entry):
    idx = ci.Index.create()
    try:
        tu = idx.parse(entry["file"], args=tm.args_of(entry))
    except ci.TranslationUnitLoadError as e:
        return entry["file"], str(e), {}
    found = {}

    def visit(c):
        for k in c.get_children():
            kind = k.kind
            if kind in (ci.CursorKind.NAMESPACE, ci.CursorKind.LINKAGE_SPEC, ci.CursorKind.UNEXPOSED_DECL):
                visit(k)
                continue
            if kind in (ci.CursorKind.STRUCT_DECL, ci.CursorKind.CLASS_DECL):
                if tm.ours(k):
                    visit(k)
                continue
            if kind not in FUN or not k.is_definition() or not tm.ours(k):
                continue
            fid = USR2F.get(k.get_usr())
            if fid is None or fid in found:
                continue
            body = None
            for m in k.get_children():
                if m.kind in (ci.CursorKind.COMPOUND_STMT, ci.CursorKind.CXX_TRY_STMT):
                    body = m
            if body is None:
                continue
            toks = []
            for t in k.get_tokens():
                if t.extent.start.offset >= body.extent.start.offset:
                    break
                toks.append(t.spelling)
            par = k.semantic_parent
            found[fid] = {
                "file": os.path.relpath(body.extent.start.file.name, EP),
                "open": body.extent.start.offset, "close": body.extent.end.offset - 1,
                "try": body.kind == ci.CursorKind.CXX_TRY_STMT,
                "constexpr": "constexpr" in toks or "consteval" in toks,
                "variadic": k.type.kind == ci.TypeKind.FUNCTIONPROTO and k.type.is_function_variadic(),
                "result": tm.tinfo(k.result_type),
                "params": [{"name": p.spelling, **tm.tinfo(p.type)} for p in k.get_arguments()],
                "method": kind in (ci.CursorKind.CXX_METHOD, ci.CursorKind.CONSTRUCTOR, ci.CursorKind.DESTRUCTOR,
                                   ci.CursorKind.CONVERSION_FUNCTION),
                "static": kind == ci.CursorKind.CXX_METHOD and k.is_static_method(),
                "const": kind == ci.CursorKind.CXX_METHOD and k.is_const_method(),
                "owner": par.get_usr() if par is not None and par.kind in (ci.CursorKind.STRUCT_DECL, ci.CursorKind.CLASS_DECL) else None,
                "owner_name": tm.qual(par) if par is not None else None,
                "template": par is not None and par.kind == ci.CursorKind.CLASS_TEMPLATE,
                "kind": kind.name,
            }
    visit(tu.cursor)
    return entry["file"], None, found


def main():
    jobs = int(sys.argv[sys.argv.index("--jobs") + 1]) if "--jobs" in sys.argv else 16
    sk = json.load(open(os.path.join(WHOLE, ".build", "skeleton_index.json")))["functions"]
    usr2f = {v["usr"]: k for k, v in sk.items()}
    cc = json.load(open(os.path.join(tm.BUILD, "compile_commands.json")))
    seen, uniq = set(), []
    for e in cc:
        if "/src/EnergyPlus/" in e["file"] and e["file"].endswith(".cc") and e["file"] not in seen:
            seen.add(e["file"])
            uniq.append(e)
    out, errs = {}, {}
    t0 = time.time()
    with ProcessPoolExecutor(jobs, initializer=init, initargs=(usr2f,)) as ex:
        futs = [ex.submit(parse_unit, e) for e in uniq]
        for i, f in enumerate(as_completed(futs), 1):
            path, err, found = f.result()
            if err:
                errs[path] = err
            for fid, v in found.items():
                out.setdefault(fid, v)
            if i % 50 == 0:
                print(f"{i}/{len(uniq)} units, {len(out)} bodies, {time.time() - t0:.0f} s", flush=True)
    os.makedirs(OUT, exist_ok=True)
    json.dump(out, open(os.path.join(OUT, "bodies.json"), "w"), indent=0, sort_keys=True)
    print(f"{len(out)} of {len(sk)} skeleton functions have a body; {len(errs)} unit errors; {time.time() - t0:.0f} s")


if __name__ == "__main__":
    main()
