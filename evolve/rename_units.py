"""Neutral names for the C++ units (the rename gene, owner 2026-11-27): models should not take meaning
from identifiers, so a renamed prompt shows A, B, C... in place of every name the unit declares.

For each C++ unit in units.json, clang (libclang) finds every identifier token that refers to a
declaration in the unit's own file (functions, methods, types, fields, variables, parameters,
enumerators, template parameters); names from the standard library stay. One spelling gets one
placeholder, so the map is two-way. Placeholders are A, B, ... Z, AA, AB, ...; any that is already
a word of the unit's text, exports or notes, a Mojo keyword or a common Mojo name is skipped.
Comments are dropped. Writes evolve/rename/<unit>.json: the renamed source and exports, and the
map. api_run.py --rename reads these; it needs no libclang itself.

Run in WSL:  uv run --no-project --with libclang==18.1.1 python evolve/rename_units.py
"""
import json, os, re, sys

import clang.cindex as ci

EV = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(EV)
RESOURCE = "/usr/lib/llvm-18/lib/clang/18"
MOJO_WORDS = set("""def fn struct trait var let alias comptime if elif else for while in return raise raises try except
finally with as pass break continue and or not is True False None import from owned borrowed inout mut out ref deinit
self Self read var String Int Float64 Float32 Int64 Int32 Int8 UInt8 UInt64 Bool List Dict Optional Tuple
SIMD DType len min max abs print str range round pow Error Copyable Movable Some Writable""".split())
COMMENT = re.compile(r"//[^\n]*|/\*.*?\*/", re.S)
STD_HEADERS = ["algorithm", "array", "cmath", "cstdint", "cstdlib", "functional", "iostream", "map", "numeric",
               "optional", "set", "sstream", "stdexcept", "string", "unordered_map", "utility", "vector"]


def placeholders(taken):
    n = 0
    while True:
        n += 1
        s, k = "", n
        while k:
            k, r = divmod(k - 1, 26)
            s = chr(65 + r) + s
        if s not in taken and s not in MOJO_WORDS:
            yield s


def rename(path, exports, notes):
    # Units rely on their driver's includes; without them `std::map` does not resolve and would be
    # renamed as if the unit declared it.
    pre = [x for h in STD_HEADERS for x in ("-include", h)]
    tu = ci.Index.create().parse(path, args=["-std=c++17", "-resource-dir", RESOURCE, "-Wno-everything"] + pre)
    errors = [str(d) for d in tu.diagnostics if d.severity >= ci.Diagnostic.Error]
    raw = open(path, "rb").read()
    real = os.path.realpath(path)
    edits, spellings = [], []
    for t in tu.get_tokens(extent=tu.cursor.extent):
        if t.kind != ci.TokenKind.IDENTIFIER:
            continue
        c = t.cursor
        # The declaration the token names: what it refers to, or the token's own declaration.
        # An unresolved name (no referenced declaration, not itself a declaration) stays as it is.
        d = c.referenced if c.referenced is not None else (c if c.kind.is_declaration() else None)
        if d is None or not d.kind.is_declaration() or d.location.file is None or os.path.realpath(d.location.file.name) != real:
            continue
        if d.kind in (ci.CursorKind.TRANSLATION_UNIT, ci.CursorKind.NAMESPACE):
            continue
        name = t.spelling
        # A class template's constructor is spelled `Triple<T>`, its name token `Triple`.
        if d.spelling and name != d.spelling.split("<")[0]:   # not the name itself (operator, macro expansion)
            continue
        edits.append((t.extent.start.offset, t.extent.end.offset, name))
        if name not in spellings:
            spellings.append(name)
    text_all = raw.decode("utf-8", "replace") + "\n" + exports + "\n" + notes
    taken = set(re.findall(r"[A-Za-z_]\w*", text_all))
    gen = placeholders(taken)
    fwd = {s: next(gen) for s in spellings}
    out, last = [], 0
    for a, b, name in sorted(set(edits)):
        out.append(raw[last:a].decode("utf-8", "replace"))
        out.append(fwd[name])
        last = b
    out.append(raw[last:].decode("utf-8", "replace"))
    src = COMMENT.sub("", "".join(out))
    src = "\n".join(l for l in src.splitlines() if l.strip())
    word = lambda s: re.sub(r"\b[A-Za-z_]\w*\b", lambda m: fwd.get(m.group(0), m.group(0)), s)
    return dict(source=src, exports=word(exports), notes=word(notes), map={v: k for k, v in fwd.items()}, parse_errors=errors[:3])


def main():
    units = json.load(open(os.path.join(EV, "units.json"), encoding="utf-8"))
    os.makedirs(os.path.join(EV, "rename"), exist_ok=True)
    n = 0
    for name, u in units.items():
        if u["lang"] != "cpp" or u.get("lines"):
            continue
        r = rename(os.path.join(REPO, u["source"]), u["exports"], u["notes"] or "")
        r["unit"] = name
        json.dump(r, open(os.path.join(EV, "rename", f"{name}.json"), "w", encoding="utf-8", newline="\n"), indent=1)
        n += 1
        if r["parse_errors"]:
            print(name, "parse errors:", r["parse_errors"])
    print(f"{n} C++ units renamed into evolve/rename/")


if __name__ == "__main__":
    main()
