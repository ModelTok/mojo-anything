"""The Mojo contract of a slice and its chunks (swarm benchmark, Task 2).

Usage: evolve/swarm/contract.py <slice>

From the slice's original C++ (libclang, with the slice's shim headers), writes
slices/<slice>/chunks.json and slices/<slice>/contract.mojo. Every type the slice names in
slice.json "types" is given in full (enums as structs of comptime constants, classes and state
structs with their fields and a default __init__). Every recorded function becomes a chunk: its C++
source, its Mojo signature, the functions of the slice it calls and is called by. contract.mojo
is the module with every function body `raise Error("not ported: <key>")`; the swarm's agents
each write one body, and `assemble` glues them in.

Type map (the units' map in api_run): double -> Float64, int and size_t -> Int, bool -> Bool,
char -> UInt8, std::string and std::string_view -> String, nlohmann::json -> emberjson Value,
std::vector<T> -> List[T], std::pair<A, B> -> Tuple[A, B], std::unordered_map<K, V> -> Dict[K, V],
std::unique_ptr<T> -> T, std::function<double(double)> -> a parameter F: def(Float64) raises ->
Float64. A non-const reference parameter is `mut`; a non-const method takes `mut self`. Every
function `raises`.
"""
import collections, json, os, re, sys

try:
    import clang.cindex as ci
except ImportError:  # needed only to read C++ (main); judge.py and swarm.py import the helpers
    ci = None

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from record import EP, RESOURCE, SW, THIRD, qualified, walk  # noqa: E402

MOJO_KEYWORDS = set("""def fn struct trait var let alias comptime if elif else for while in return raise raises
try except finally with as pass break continue and or not is True False None import from owned mut out ref
deinit self Self read lambda yield global nonlocal del async await assert class match type""".split())
INDENT = "    "


def ident(n):
    return n + "_" if n in MOJO_KEYWORDS else n


class Mapper:
    def __init__(self, types):
        self.types = types  # qualified C++ name -> Mojo name
        self.uses_json = False

    def map(self, t):
        t = t.get_canonical()
        if t.kind in (ci.TypeKind.LVALUEREFERENCE, ci.TypeKind.RVALUEREFERENCE):
            return self.map(t.get_pointee())
        s = re.sub(r"\bconst\b\s*", "", t.spelling).strip()
        prim = {"double": "Float64", "float": "Float64", "int": "Int", "long": "Int", "unsigned long": "Int",
                "unsigned int": "Int", "long long": "Int", "bool": "Bool", "char": "UInt8", "unsigned char": "UInt8"}
        if s in prim:
            return prim[s]
        if s.startswith(("std::basic_string<char", "std::basic_string_view<char", "std::__cxx11::basic_string<char")):
            return "String"
        if s.startswith("nlohmann::"):
            self.uses_json = True
            return "Value"
        d = t.get_declaration()
        q = qualified(d) if d is not None and d.kind != ci.CursorKind.NO_DECL_FOUND else ""
        if q in self.types:
            return self.types[q]
        args = [t.get_template_argument_type(i) for i in range(max(t.get_num_template_arguments(), 0))]
        if s.startswith("std::vector<"):
            return f"List[{self.map(args[0])}]"
        if s.startswith("std::pair<"):
            return f"Tuple[{self.map(args[0])}, {self.map(args[1])}]"
        if s.startswith(("std::unordered_map<", "std::map<")):
            return f"Dict[{self.map(args[0])}, {self.map(args[1])}]"
        if s.startswith("std::unique_ptr<"):
            return self.map(args[0])
        if s.startswith("std::function<"):
            return "FUNCTION"
        raise SystemExit(f"contract.py: no Mojo type for C++ `{t.spelling}` (canonical `{s}`)")


def mut_ref(t):
    return t.kind == ci.TypeKind.LVALUEREFERENCE and not t.get_pointee().is_const_qualified()


def default_value(field, mtype, raw, types):
    """The field's default initialiser in Mojo; the type's empty value when it has none."""
    text = raw[field.extent.start.offset:field.extent.end.offset].decode()
    m = re.search(r"=\s*(.+)$", text, re.S) or re.search(r"(\{.*\})\s*$", text, re.S)
    init = m.group(1).strip() if m else ""
    if init in ("", "{}"):
        return {"Float64": "0.0", "Int": "0", "Bool": "False", "UInt8": "0", "String": 'String("")'}.get(mtype, f"{mtype}()")
    if init in ("true", "false"):
        return init.capitalize()
    if re.fullmatch(r"'.'", init):
        return str(ord(init[1]))
    if re.fullmatch(r"-?\d+(\.\d*)?([eE]-?\d+)?", init):
        return init if mtype != "Float64" or "." in init or "e" in init.lower() else init + ".0"
    em = re.fullmatch(r"([\w:]+)::(\w+)", init)
    if em and mtype in types.values():
        return f"{mtype}.{em.group(2)}"
    if init.startswith("std::make_unique"):
        return f"{mtype}()"
    raise SystemExit(f"contract.py: cannot translate the default `{init}` of field {field.spelling}")


def emit_enum(c, name):
    vals = [(k.spelling, k.enum_value) for k in c.get_children() if k.kind == ci.CursorKind.ENUM_CONSTANT_DECL]
    lines = ["@fieldwise_init", f"struct {name}(Copyable, Movable, Equatable, ImplicitlyCopyable):",
             f'{INDENT}"""C++ enum {qualified(c)}."""', f"{INDENT}var value: Int"]
    lines += [f"{INDENT}comptime {ident(v)} = {name}({n})" for v, n in vals]
    lines += ["", f"{INDENT}def __eq__(self, other: Self) -> Bool:", f"{INDENT * 2}return self.value == other.value",
              "", f"{INDENT}def __ne__(self, other: Self) -> Bool:", f"{INDENT * 2}return self.value != other.value"]
    return "\n".join(lines) + "\n"


def emit_struct(c, name, mapper, types, skip):
    raw = open(c.extent.start.file.name, "rb").read()
    fields = [k for k in c.get_children() if k.kind == ci.CursorKind.FIELD_DECL and k.spelling not in skip]
    lines = [f"struct {name}(Copyable, Movable):", f'{INDENT}"""C++ {qualified(c)}."""']
    inits = []
    for f in fields:
        mt = mapper.map(f.type)
        lines.append(f"{INDENT}var {ident(f.spelling)}: {mt}")
        inits.append(f"{INDENT * 2}self.{ident(f.spelling)} = {default_value(f, mt, raw, types)}")
    lines += ["", f"{INDENT}def __init__(out self):"] + (inits or [f"{INDENT * 2}pass"])
    return "\n".join(lines) + "\n"


def signature(c, mapper, owner):
    params, out = [], []
    generic = ""
    for p in c.get_arguments():
        mt = mapper.map(p.type)
        kind = "state" if mt == "EnergyPlusData" else "function" if mt == "FUNCTION" else "value"
        conv = "mut" if mut_ref(p.type) else "read"
        name = ident(p.spelling)
        if kind == "function":
            generic = "[F: def(Float64) raises -> Float64]"
            out.append(f"{name}: F")
            mt = "F"
        else:
            out.append(f"{'mut ' if conv == 'mut' else ''}{name}: {mt}")
        params.append({"name": name, "type": mt, "conv": conv, "kind": kind})
    self_kind = None
    if owner:
        self_kind = "static" if c.is_static_method() else ("read" if c.is_const_method() else "mut")
        if self_kind != "static":
            out.insert(0, "mut self" if self_kind == "mut" else "self")
    rt = c.result_type
    ret = None if rt.kind == ci.TypeKind.VOID else mapper.map(rt)
    sig = f"def {ident(c.spelling)}{generic}({', '.join(out)}) raises" + (f" -> {ret}" if ret else "") + ":"
    if self_kind == "static":
        sig = "@staticmethod\n" + sig
    return sig, params, ret, self_kind


def stub(fn):
    return fn["signature"] + f'\n{INDENT}raise Error("not ported: {fn["id"]}")\n'


IMPORT = re.compile(r"^(from\s+\S+\s+import\s+.+|import\s+.+)$")


def split_imports(code):
    imports, body = [], []
    for line in code.splitlines():
        (imports if IMPORT.match(line.strip()) and not line.startswith((" ", "\t")) else body).append(line)
    return imports, "\n".join(body).strip("\n") + "\n"


def assemble(chunks, bodies, header):
    """The module: header imports, chunk imports, types, then free functions; a class's method
    chunks are indented into its struct. `bodies` maps a function id to its Mojo text (a whole
    `def`); ids without one get the contract stub. Returns the text and, per function id, its
    (first line, last line), 1-based."""
    fns = [c for c in chunks if c["kind"] == "function"]
    imports, blocks, spans = list(header), [], {}
    text = {}  # never written into `chunks`: the judge assembles one Slice's chunks from many threads
    for c in fns:
        imp, body = split_imports(bodies.get(c["id"]) or stub(c))
        imports += imp
        text[c["id"]] = body
    out = []
    seen = set()
    for line in imports:
        if line not in seen:
            seen.add(line)
            out.append(line)
    out.append("")

    def add(text, key=None):
        start = len(out) + 1
        out.extend(text.rstrip("\n").split("\n"))
        if key:
            spans[key] = (start, len(out))
        out.append("")

    for t in [c for c in chunks if c["kind"] == "type"]:
        add(t["code"].rstrip("\n"))
        if out[-1] == "":
            out.pop()
        for f in [f for f in fns if f["owner"] == t["mojo_name"]]:
            out.append("")
            add("\n".join(INDENT + l if l else l for l in text[f["id"]].rstrip("\n").split("\n")), f["id"])
        out.append("")
    for f in [f for f in fns if not f["owner"]]:
        add(text[f["id"]], f["id"])
        out.append("")
    return "\n".join(out).rstrip("\n") + "\n", spans


def main():
    if ci is None:  # re-run under uv with libclang
        os.execvp("uv", ["uv", "run", "--no-project", "--with", "libclang==18.1.1", "python", *sys.argv])
    name = sys.argv[1]
    d = os.path.join(SW, "slices", name)
    sl = json.load(open(os.path.join(d, "slice.json")))
    shim = os.path.join(d, "shim")
    args = ["-std=c++20", "-resource-dir", RESOURCE, "-x", "c++"] + ([f"-I{shim}"] if os.path.isdir(shim) else []) + \
        [f"-I{os.path.join(EP, 'src')}"] + [f"-I{t}" for t in THIRD] + sl.get("cxxflags", [])
    import record
    work = os.path.join(SW, ".build", name + "-contract")
    os.makedirs(work, exist_ok=True)
    units = []
    for s in sl["sources"]:
        p = os.path.join(work, os.path.basename(s["path"]))
        text = record.extract(s["path"], s["extract"], s["namespace"], s["prelude"]) if "extract" in s \
            else open(os.path.join(EP, s["path"])).read()
        if "extract" not in s:  # parse the original in place, so its own includes resolve
            p = os.path.join(EP, s["path"])
        else:
            open(p, "w").write(text)
        units.append(p)
    types = {q: q.split("::")[-1] for q in sl.get("types", [])}
    mapper = Mapper(types)
    defs, type_cursors, usr_key = {}, {}, {}
    # Functions defined in the slice's headers (IdfParser::convertToUpper) count as the slice's own.
    own = {os.path.realpath(u) for u in units} | {os.path.realpath(os.path.join(EP, h)) for h in sl.get("headers", [])}
    taken = set()
    for u in units:
        tu = ci.Index.create().parse(u, args=args)
        errs = [str(x) for x in tu.diagnostics if x.severity >= ci.Diagnostic.Error]
        if errs:
            sys.exit(f"libclang cannot parse {u}:\n" + "\n".join(errs[:8]))
        counts = collections.Counter()
        found = []
        for c in walk(tu.cursor):
            if c.kind in (ci.CursorKind.FUNCTION_DECL, ci.CursorKind.CXX_METHOD) and c.is_definition() and \
                    c.location.file and os.path.realpath(c.location.file.name) in own and \
                    (os.path.realpath(c.location.file.name), c.location.offset) not in taken:
                taken.add((os.path.realpath(c.location.file.name), c.location.offset))
                found.append(c)
            if c.kind in (ci.CursorKind.ENUM_DECL, ci.CursorKind.CLASS_DECL, ci.CursorKind.STRUCT_DECL) and \
                    c.is_definition() and qualified(c) in types:
                type_cursors.setdefault(qualified(c), c)
        for c in sorted(found, key=lambda c: (c.location.file.name, c.location.offset)):
            q = qualified(c)
            counts[q] += 1
            key = q if f"{q}~1" not in sl["functions"] else f"{q}~{counts[q]}"
            if key in sl["functions"]:
                defs[key] = c
                usr_key[c.get_usr()] = key
    missing = [k for k in sl["functions"] if k not in defs]
    if missing:
        sys.exit(f"functions not found: {missing}")
    if set(types) - set(type_cursors):
        sys.exit(f"types not found: {sorted(set(types) - set(type_cursors))}")
    chunks = []
    for q in sl["types"]:
        c = type_cursors[q]
        code = emit_enum(c, types[q]) if c.kind == ci.CursorKind.ENUM_DECL else \
            emit_struct(c, types[q], mapper, types, set(sl.get("skip_fields", [])))
        chunks.append({"id": q, "kind": "type", "name": q, "mojo_name": types[q], "code": code})
    fns = []
    for key in sl["functions"]:
        c = defs[key]
        owner = c.semantic_parent
        owner_name = types.get(qualified(owner)) if owner.kind in (ci.CursorKind.CLASS_DECL, ci.CursorKind.STRUCT_DECL) else None
        if owner.kind in (ci.CursorKind.CLASS_DECL, ci.CursorKind.STRUCT_DECL) and not owner_name:
            sys.exit(f"{key}: its class {qualified(owner)} is not in slice.json types")
        sig, params, ret, self_kind = signature(c, mapper, owner_name)
        raw = open(c.extent.start.file.name, "rb").read()
        callees = []
        for k in walk(c):
            if k.kind == ci.CursorKind.CALL_EXPR and k.referenced is not None:
                ck = usr_key.get(k.referenced.get_usr())
                if ck and ck != key and ck not in callees:
                    callees.append(ck)
        comment = (c.raw_comment or "").strip().splitlines()
        short = q = qualified(c)
        mojo_name = (f"{owner_name}." if owner_name else "") + ident(c.spelling) + (key[len(short):] if "~" in key else "")
        fns.append({"id": key, "kind": "function", "name": c.spelling, "mojo_name": mojo_name, "owner": owner_name,
                    "cpp": raw[c.extent.start.offset:c.extent.end.offset].decode(), "signature": sig,
                    "params": params, "ret": ret, "self": self_kind, "callees": callees, "callers": [],
                    "summary": re.sub(r"^\s*//+\s*", "", comment[0]) if comment else "",
                    "tokens": len(re.findall(r"\w+|[^\w\s]", raw[c.extent.start.offset:c.extent.end.offset].decode()))})
    for f in fns:
        for g in fns:
            if f["id"] in g["callees"]:
                f["callers"].append(g["id"])
    for i, text in enumerate(sl.get("constants", [])):  # file-level constants the functions use
        nm = re.match(r"(?:comptime|def) (\w+)", text).group(1)
        chunks.append({"id": f"const:{nm}", "kind": "type", "name": nm, "mojo_name": nm, "code": text + "\n"})
    chunks += fns
    header = ["from emberjson import Array, Object, Value"] if mapper.uses_json else []
    for c in chunks:
        if c["kind"] == "type":
            mapper.uses_json = mapper.uses_json or "Value" in c["code"]
    contract, _ = assemble(chunks, {}, header)
    json.dump({"header": header, "chunks": chunks}, open(os.path.join(d, "chunks.json"), "w"), indent=1)
    open(os.path.join(d, "contract.mojo"), "w").write(contract)
    print(f"{name}: {len(fns)} functions, {len(chunks) - len(fns)} types -> chunks.json, contract.mojo")


if __name__ == "__main__":
    main()
