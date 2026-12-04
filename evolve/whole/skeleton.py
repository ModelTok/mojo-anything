"""The Mojo skeleton of EnergyPlus: every enum, record, global and function signature from the type
model, with stub bodies, as one Mojo module that must compile. No LLM: every rule is mechanical and
listed here, so the swarm only writes bodies and a reviewer can map each Mojo name back to C++.

Usage: python3 evolve/whole/skeleton.py [--build]
  -> evolve/whole/.build/skeleton/ep.mojo (+ prelude.mojo), and with --build, mojo build of it.

Mapping rules (v0):
- Names: a C++ qualified name loses its leading `EnergyPlus::` and joins the rest with `__`
  (`EnergyPlus::DXCoils::DXCoilData` -> `DXCoils__DXCoilData`); Mojo keywords get a trailing `_`.
- Integers keep their width: int -> Int32, unsigned -> UInt32, long/long long -> Int64,
  unsigned long/size_t -> UInt64, short -> Int16, char -> Int8 (x86-64), unsigned char -> UInt8,
  bool -> Bool, double -> Float64, float -> Float32.
- std::string/string_view -> String; std::vector<T> -> List[T]; std::array<T, N> -> Array[T, N];
  std::unordered_map<K, V> -> Dict[K, V]; std::map/std::set/std::function/shared_ptr and
  third-party types -> prelude placeholders (named after the C++ type) until their glossary exists.
- ObjexxFCL Array1D..4D<T>, Optional<T>, EPVector<T> -> prelude placeholders with the same names,
  replaced by the translated ObjexxFCL module.
- std::unique_ptr<T> -> Optional[T]; a raw pointer T* -> Optional[Pointer[T, MutUntrackedOrigin]].
- Enums -> a struct holding the underlying integer, with one comptime constant per enumerator.
- Records -> structs; base-class fields are copied into each derived struct, bases first
  (inheritance flattening); every struct has a no-argument __init__ setting each field to its
  type's default.
- Functions -> `def` with `raises`; a non-const reference parameter is `mut`, a by-value one is
  `var`, a const reference is read-only. Methods stay inside their struct (`mut self`, `self`, or
  @staticmethod). Bodies raise `not ported: <id>`.
"""
import collections, json, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, ".build")
OUT = os.path.join(B, "skeleton")
REPO = os.path.dirname(os.path.dirname(HERE))
KEYWORDS = set("""def fn struct trait var let alias comptime if elif else for while in return raise raises try
except finally with as pass break continue and or not is True False None import from owned mut out ref deinit
self Self read lambda yield global nonlocal del async await assert class match type""".split())
INDENT = "    "

PRIM = {"double": "Float64", "float": "Float32", "int": "Int32", "unsigned int": "UInt32", "long": "Int64",
        "long long": "Int64", "unsigned long": "UInt64", "unsigned long long": "UInt64", "short": "Int16",
        "unsigned short": "UInt16", "char": "Int8", "signed char": "Int8", "unsigned char": "UInt8", "bool": "Bool",
        "long double": "Float64", "std::size_t": "UInt64", "size_t": "UInt64"}
DEFAULT = {"Float64": "0.0", "Float32": "0.0", "Bool": "False", "String": 'String("")'}
REAL_OBJEXX = {"Array1D": "Array1D", "Array2D": "Array2D", "Array3D": "Array3D", "ObjexxFCL__Optional": "Optional",
               "IndexRange": "IndexRange"}  # Mojo name -> module in glossary/objexx/objexx
OBJEXX = ("Array1D", "Array2D", "Array3D", "Array4D", "Array5D", "Array1S", "Array2S", "Array1A", "Array2A",
          "Optional", "Vector2", "Vector3", "MArray1", "Array1", "Array2", "Array")


BUILTINS = set("""Error String List Dict Optional Tuple Array Pointer Set Span Variant Int UInt Bool Float16 Float32
Float64 Int8 Int16 Int32 Int64 UInt8 UInt16 UInt32 UInt64 SIMD Scalar Some AnyType Copyable Movable Equatable
Writable Stringable Hashable KeyElement Range Iterator Origin Python PythonObject Path Counter Deque StringSlice
StaticString Byte NoneType Writer Hasher Interval LinkedList BinaryHeap BitSet Comparable Boolable Sized Intable
abs min max print len range round pow sqrt exp log floor ceil sin cos tan atan atan2 isnan isinf repr hash
ImplicitlyCopyable Absable Powable Roundable Floorable Ceilable Truncable Indexer main OwnedPointer ArcPointer""".split())


def ident(n):
    n = re.sub(r"\W", "_", n)
    return n + "_" if n in KEYWORDS or n in BUILTINS else n


def mname(q):
    q = re.sub(r"^EnergyPlus::", "", q)
    q = re.sub(r"\(anonymous[^)]*\)::", "anon__", q)
    return ident("__".join(p for p in q.split("::") if p))


def split_args(s):
    """Top-level comma split of a template argument list."""
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch in "<([":
            depth += 1
        elif ch in ">)]":
            depth -= 1
        if ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


class Types:
    def __init__(self, tm):
        self.records = {r["name"]: r for r in tm["records"].values() if r["kind"] != "CLASS_TEMPLATE"}
        self.enums = {e["name"]: e for e in tm["enums"].values()}
        self.typedefs = {t["name"]: t for t in tm["typedefs"].values()}
        self.placeholders = {}  # Mojo name -> number of type parameters
        self.unmapped = collections.Counter()

    def ph(self, name, n=0):
        name = re.sub(r"\W", "_", name)
        self.placeholders[name] = max(n, self.placeholders.get(name, 0))
        return name

    def emitted_name(self, mojo_name):
        """True when `mojo_name` is an emitted enum (its constants translate as initialisers)."""
        if not hasattr(self, "_enum_names"):
            self._enum_names = {mname(e) for e in self.enums if self.emitted(e)}
        return mojo_name in self._enum_names

    def emitted(self, t):
        """True when the record or enum `t` is emitted as Mojo (EnergyPlus's own, for now)."""
        r = self.records.get(t) or self.enums.get(t)
        return r is not None and r["file"].startswith("src/EnergyPlus/")

    def map(self, t):
        """C++ canonical type spelling -> Mojo type."""
        t = re.sub(r"\b(const|volatile|struct|class|enum)\b", "", t).strip()
        t = re.sub(r"\s+", " ", t)
        if t.endswith("&&") or t.endswith("&"):
            return self.map(t.rstrip("&").strip())
        if t.endswith("*"):
            inner = t[:-1].strip()
            if inner in ("char", ""):
                return "String"  # C string
            if inner == "void":
                return self.ph("VoidPtr")
            return f"Optional[Pointer[{self.map(inner)}, MutUntrackedOrigin]]"
        if t in PRIM:
            return PRIM[t]
        m = re.fullmatch(r"([\w:]+)<(.*)>", t)
        base, args = (m.group(1), split_args(m.group(2))) if m else (t, [])
        short = base.split("::")[-1]
        if base in ("std::basic_string", "std::__cxx11::basic_string", "std::basic_string_view") or t in ("std::string", "std::string_view"):
            return "String"
        if base == "std::vector":
            return f"List[{self.map(args[0])}]"
        if base == "std::array":
            return f"Array[{self.map(args[0])}, {re.sub(r'[^0-9]', '', args[1]) or args[1]}]"
        args = [a for a in args if not re.match(r"std::(less|allocator|hash|equal_to|char_traits|default_delete)\b", a)]
        if base == "std::unordered_map":
            k = self.map(args[0])
            if k == "String" or k in PRIM.values():
                return f"Dict[{k}, {self.map(args[1])}]"
            base = "std::unordered_map_rec"  # a record key needs Mojo's KeyElement: placeholder for now
        if base == "std::unique_ptr":
            return f"Optional[OwnedPointer[{self.map(args[0])}]]"
        if base == "std::shared_ptr":
            return f"Optional[ArcPointer[{self.map(args[0])}]]"
        if base == "std::pair":
            return f"Tuple[{self.map(args[0])}, {self.map(args[1])}]"
        if base.startswith("ObjexxFCL::") and short in ("Optional", "Array", "Vector2", "Vector3"):
            short = "ObjexxFCL__" + short  # these names would shadow Mojo's own Optional and Array
        if base.startswith("ObjexxFCL::") or base == "EnergyPlus::EPVector" or short in ("EPVector",):
            return f"{self.ph(short, len(args))}[{', '.join(self.map(a) for a in args)}]" if args else self.ph(short)
        if base.startswith("std::"):
            name = "Std" + "".join(p.capitalize() for p in re.split(r"[_:]+", base[5:]) if p)
            return f"{self.ph(name, len(args))}[{', '.join(self.map(a) for a in args)}]" if args else self.ph(name)
        if self.emitted(t):
            return mname(t)
        if t in self.records or t in self.enums:  # third party: translated later
            return self.ph("Ext_" + mname(t))
        if t in self.typedefs and self.typedefs[t]["canonical"].strip() != t:
            return self.map(self.typedefs[t]["canonical"])
        # a type declared outside the type model (third party, template instance): a placeholder
        self.unmapped[t] += 1
        return self.ph("Ext_" + mname(re.sub(r"<.*", "", t)))


NUM = re.compile(r"^(\d+\.\d*|\.\d+|\d+)([eE][-+]?\d+)?([fFlLuU]*)$")
LIMITS = {"max": "1.7976931348623157e308", "lowest": "-1.7976931348623157e308", "min": "2.2250738585072014e-308",
          "epsilon": "2.220446049250313e-16"}


def cexpr(text, T, globals_by_name, want=None):
    """A C++ constant expression (libclang tokens joined by spaces) -> Mojo, or None when it uses
    something with no mechanical translation. Float literals become Float64(...) so arithmetic is done
    in double, as in C++ (Mojo folds bare literals exactly)."""
    toks = text.split()
    if toks and toks[0] == "(" and toks.count("(") > toks.count(")"):
        toks.append(")")  # libclang's extent of `T x("...")` stops before the closing parenthesis
    if len(toks) >= 2 and toks[0] == "(" and toks[-1] == ")" and toks.count("(") == 1:
        toks = toks[1:-1]  # direct initialisation T x(v) is T x = v
    out, i = [], 0
    while i < len(toks):
        t = toks[i]
        if t.startswith('"'):
            out.append(t)
        elif NUM.match(t):
            m = NUM.match(t)
            body, exp, suf = m.group(1), m.group(2) or "", m.group(3).lower()
            is_float = "." in body or exp or "f" in suf
            if is_float:
                body = ("0" + body if body.startswith(".") else body)
                body = body + "0" if body.endswith(".") else body
                out.append(f"Float64({body}{exp})")
            else:
                out.append(body)
        elif t in ("true", "false"):
            out.append(t.capitalize())
        elif t == "nullptr":
            out.append("None")
        elif t in ("+", "-", "*", "/", "(", ")", ",", "<", ">", "<=", ">=", "==", "!=", "%"):
            out.append(t)
        elif t == "{":
            out.append("[")
        elif t == "}":
            out.append("]")
        elif t == "static_cast" and i + 3 < len(toks) and toks[i + 1] == "<":
            j = toks.index(">", i)
            ty = " ".join(toks[i + 2:j])
            mt = PRIM.get(ty)
            if mt is None:
                return None
            out.append(mt)
            i = j
        elif re.match(r"^[A-Za-z_]\w*$", t):
            # a (possibly qualified) name: gather A :: B :: c
            parts = [t]
            while i + 2 < len(toks) and toks[i + 1] == "::" and re.match(r"^[A-Za-z_]\w*$", toks[i + 2]):
                parts.append(toks[i + 2])
                i += 2
            q = "::".join(parts)
            if q.startswith("std::numeric_limits"):
                return None
            scope = "::".join(parts[:-1])
            enum = next((e for e in T.enums if e == scope or e.endswith("::" + scope)), None) if len(parts) > 1 else None
            if enum and T.emitted(enum):
                tail = ".value" if want and re.fullmatch(r"U?Int\d+", want) else ""
                out.append(f"{mname(enum)}.{ident(parts[-1])}{tail}")
            else:
                g = next((g for g in globals_by_name.get(parts[-1], []) if g.endswith(q)), None)
                if g is None:
                    return None
                out.append(mname(g))
        else:
            return None
        i += 1
    s = " ".join(out)
    s = re.sub(r"\(\s+", "(", s)
    s = re.sub(r"\s+\)", ")", s)
    s = re.sub(r"\s+,", ",", s)
    s = re.sub(r"\[\s+", "[", s)
    s = re.sub(r"\s+\]", "]", s)
    return s


def default_of(mt):
    if mt in DEFAULT:
        return DEFAULT[mt]
    if re.fullmatch(r"U?Int\d+", mt):
        return "0"
    if mt.startswith("Optional["):
        return "None"
    if mt.startswith("Array["):
        inner = split_args(mt[6:-1])[0]
        return f"{mt}(fill={default_of(inner)})"
    return f"{mt}()"


def emit_enum(e):
    name = mname(e["name"])
    under = PRIM.get(e["underlying"].replace("const ", ""), "Int32")
    lines = ["@fieldwise_init", f"struct {name}(Copyable, Defaultable, Movable, Equatable, ImplicitlyCopyable):",
             f'{INDENT}"""C++ enum {e["name"]} ({e["file"]}:{e["line"]})."""', f"{INDENT}var value: {under}"]
    lines += [f"{INDENT}comptime {ident(v)} = {name}({n})" for v, n in e["values"]]
    lines += ["", f"{INDENT}def __init__(out self):", f"{INDENT * 2}self.value = 0",
              "", f"{INDENT}def __eq__(self, other: Self) -> Bool:", f"{INDENT * 2}return self.value == other.value"]
    return "\n".join(lines)


def all_fields(rec, recs_by_usr, seen=None):
    """Fields of a record with its bases' fields first (flattening)."""
    out = []
    for b in rec["bases"]:
        base = recs_by_usr.get(b["usr"])
        if base is not None:
            out += all_fields(base, recs_by_usr)
    return out + rec["fields"]


GLOBALS = {}  # short name -> [qualified names]; filled in main
STATS = collections.Counter()
PRUNE_PATH = os.path.join(B, "skeleton_prune.json")
PRUNE = json.load(open(PRUNE_PATH)) if os.path.exists(PRUNE_PATH) else {"globals": [], "field_inits": [], "defaults": []}
UNTRANSLATED = {"globals": [], "field_inits": [], "defaults": []}  # left for the swarm


def signature(f, T, owner_kind):
    params, conv = [], []
    # defaults: C++ allows them only on trailing parameters; keep the longest translatable suffix
    defaults = [None] * len(f["params"])
    for i in range(len(f["params"]) - 1, -1, -1):
        if f["name"] in PRUNE["defaults"]:
            UNTRANSLATED["defaults"].append(f["name"])
            break
        d = f["params"][i].get("default")
        if not d:
            break
        mt = T.map(f["params"][i]["canonical"])
        e = cexpr(d, T, GLOBALS, want=mt)
        STATS["default " + ("ok" if e else "untranslated")] += 1
        if e is None:
            break
        defaults[i] = e
    for i, p in enumerate(f["params"]):
        raw = p["spelling"]
        mt = T.map(p["canonical"])
        name = "p_" + ident(p["name"] or f"arg{i}")
        dflt = f" = {defaults[i]}" if defaults[i] else ""
        if raw.rstrip().endswith("&") and not raw.lstrip().startswith("const ") and " const &" not in raw:
            params.append(f"mut {name}: {mt}")
        elif raw.rstrip().endswith("&"):
            params.append(f"{name}: {mt}{dflt}")
        else:
            params.append(f"var {name}: {mt}{dflt}")
    res = f["result"]["canonical"]
    ret = "" if res == "void" else f" -> {T.map(res)}"
    if owner_kind == "static":
        head = "@staticmethod\n"
    elif owner_kind == "const":
        params.insert(0, "self")
        head = ""
    elif owner_kind == "mut":
        params.insert(0, "mut self")
        head = ""
    else:
        head = ""
    return head, f"({', '.join(params)}) raises{ret}"


def main():
    tm = json.load(open(os.path.join(B, "typemodel.json")))
    keep = lambda v: v["file"].startswith("src/EnergyPlus/")
    T = Types(tm)
    recs_by_usr = tm["records"]
    templates = {r["name"] for r in tm["records"].values() if r["kind"] == "CLASS_TEMPLATE"}
    recs = {u: r for u, r in tm["records"].items() if keep(r) and r["kind"] != "CLASS_TEMPLATE" and r["name"] not in templates}
    enums = {u: e for u, e in tm["enums"].items() if keep(e)}
    fns = {u: f for u, f in tm["functions"].items() if keep(f) and f["kind"] not in ("FUNCTION_TEMPLATE", "DESTRUCTOR")}
    methods_of = collections.defaultdict(list)
    free = []
    for u, f in fns.items():
        owner = "::".join(f["name"].split("::")[:-1])
        if f["kind"] in ("CXX_METHOD", "CONSTRUCTOR", "CONVERSION_FUNCTION") and owner in T.records:
            methods_of[owner].append((u, f))
        else:
            free.append((u, f))
    out = ["# Generated by evolve/whole/skeleton.py from the EnergyPlus type model. Do not edit.",
           "from std.collections import Dict, Array", "from std.memory import OwnedPointer, ArcPointer", "from std.os import abort",
           "from prelude import *", ""]
    for u, e in sorted(enums.items(), key=lambda x: x[1]["name"]):
        out += [emit_enum(e), ""]
    # constants: C++ const/constexpr globals -> comptime (string tables become StaticString arrays)
    gl = {u: g for u, g in tm["globals"].items() if keep(g) and g.get("definition")}
    for g in gl.values():
        GLOBALS.setdefault(g["name"].split("::")[-1], []).append(g["name"])
    emitted_g = set()
    for u, g in sorted(gl.items(), key=lambda x: x[1]["name"]):
        nm = mname(g["name"])
        if nm in emitted_g or not g.get("init"):
            STATS["global no initialiser" if not g.get("init") else "global duplicate"] += 1
            continue
        c = re.sub(r"\bconst\b", "", g["canonical"]).strip()
        c = re.sub(r"std::basic_string_view<char>|std::basic_string<char>|char \*", "SV", c)
        if c == "SV":
            mt = "StaticString"
        else:
            m = re.fullmatch(r"std::array<(.+), (\d+)>", c)
            if m:
                inner = "StaticString" if m.group(1).strip() == "SV" else PRIM.get(m.group(1).strip()) or T.map(m.group(1))
                mt = f"Array[{inner}, {m.group(2)}]"
            else:
                mt = PRIM.get(c) or (mname(c) if T.emitted(c) else None)
        e = cexpr(g["init"], T, GLOBALS, want=mt) if mt else None
        if e is None or nm in PRUNE["globals"]:
            STATS["global untranslated" if e is None else "global pruned by build"] += 1
            UNTRANSLATED["globals"].append(g["name"])
            continue
        if re.fullmatch(r"U?Int\d+", mt) and not re.fullmatch(r"-?\d+", e):
            e = f"{mt}({e})"  # C++ converts the constant implicitly
        if e.startswith("(") and e.endswith(")") and mt.startswith("Array"):
            e = "[" + e[1:-1] + "]"
        out.append(f"comptime {nm}: {mt} = {e}")
        emitted_g.add(nm)
        STATS["global ok"] += 1
    out.append("")
    ids = {}  # short function id -> USR; stubs and prompts carry the id
    index = {"functions": {}, "structs": {}}  # for the swarm: what each id is, and each struct's text

    def note(usr, f, mojo_name, owner, head, sig):
        index["functions"][fid(usr)] = {"usr": usr, "cpp": f["name"], "mojo": mojo_name, "owner": owner,
                                        "decl": (head.strip() + "\n" if head.strip() else "") + f"def {mojo_name.split('.')[-1]}{sig}:",
                                        "file": f["file"], "body": f.get("body")}

    def fid(usr):
        if usr not in ids:
            ids[usr] = f"F{len(ids) + 1}"
        return ids[usr]

    def sig_key(name, f):  # Mojo overloads on parameter types only (not conventions, names or defaults)
        return (name, tuple(T.map(p["canonical"]) for p in f["params"]))

    # Copyability, as in C++: a record holding a unique_ptr (or a record that cannot be copied) is move-only.
    ftypes = {mname(r["name"]): [T.map(fl["canonical"]) for fl in all_fields(r, recs_by_usr)] for r in recs.values()}
    move_only = {n for n, ts in ftypes.items() if any("OwnedPointer" in t for t in ts)}
    changed = True
    while changed:
        changed = False
        for n, ts in ftypes.items():
            if n not in move_only and any(re.search(rf"\b{re.escape(m)}\b", t) for t in ts for m in move_only):
                move_only.add(n)
                changed = True
    names_used = collections.Counter()
    for u, r in sorted(recs.items(), key=lambda x: x[1]["name"]):
        name = mname(r["name"])
        names_used[name] += 1
        if names_used[name] > 1:
            continue
        fields = all_fields(r, recs_by_usr)
        index.setdefault("cpp_of", {})[name] = r["name"]
        # Copyable + Defaultable: ObjexxFCL arrays hold ElementType = Copyable & Defaultable values. A record
        # holding a unique_ptr cannot be copied in C++; its copy constructor aborts (probe/nocopy.mojo), and
        # Mojo 1.2 copies only when asked (.copy()), so a faithful body never reaches it.
        traits = "Copyable, Defaultable, Movable"
        lines = [f"struct {name}({traits}):", f'{INDENT}"""C++ {r["name"]} ({r["file"]}:{r["line"]})'
                 + (f"; bases: {', '.join(b['type'] for b in r['bases'])}" if r["bases"] else "") + '."""']
        inits, seen = [], set()
        for fl in fields:
            fn = ident(fl["name"])
            if fn in seen:
                continue
            seen.add(fn)
            mt = T.map(fl["canonical"])
            lines.append(f"{INDENT}var {fn}: {mt}")
            # [C++ name, Mojo name, Mojo type, C++ canonical type]: the replay decoders are generated from this
            index.setdefault("fields", {}).setdefault(name, []).append([fl["name"], fn, mt, fl["canonical"]])
            init = fl.get("init")
            e = None
            if init and init not in ("{}", "{ }"):
                inner = init[1:-1].strip() if init.startswith("{") and init.endswith("}") and init.count("{") == 1 else init
                e = cexpr(inner, T, GLOBALS, want=mt) if (mt in PRIM.values() or mt in ("Bool",) or T.emitted_name(mt)) else None
                if e is not None and f"{name}.{fn}" in PRUNE["field_inits"]:
                    e = None
                STATS["field init " + ("ok" if e else "untranslated")] += 1
                if e is None:
                    UNTRANSLATED["field_inits"].append(f"{name}.{fn} = {init}")
            if e is not None and re.fullmatch(r"U?Int\d+", mt) and "Float64(" not in e:
                e = f"{mt}({e})" if not re.fullmatch(r"-?\d+", e) else e
            inits.append(f"{INDENT * 2}self.{fn} = {e if e is not None else default_of(mt)}")
        lines += ["", f"{INDENT}def __init__(out self):"] + (inits or [f"{INDENT * 2}pass"])
        if name in move_only:
            lines += ["", f"{INDENT}def __init__(out self, *, copy: Self):",
                      f'{INDENT * 2}abort("C++ {r["name"]} cannot be copied: it holds a std::unique_ptr")']
        sigs = set()
        for mu, m in sorted(methods_of[r["name"]], key=lambda x: x[1]["line"]):
            if m["kind"] == "CONSTRUCTOR":
                continue  # constructors other than the default come with the bodies (v0)
            kind = "static" if m.get("static") else "const" if m.get("const") else "mut"
            head, sig = signature(m, T, kind)
            mn = ident(m["name"].split("::")[-1])
            if mn.startswith("operator"):
                continue  # operators map to dunder methods with the bodies (v0)
            key = sig_key(mn, m)
            if key in sigs:
                continue
            sigs.add(key)
            note(mu, m, f"{name}.{mn}", name, head, sig)
            lines += ["", INDENT + head.replace("\n", "\n" + INDENT) + f"def {mn}{sig}:",
                      f'{INDENT * 2}raise Error("not ported: {fid(mu)}")']
        index["structs"][name] = "\n".join(lines)
        out += ["\n".join(lines), ""]
    sigs = set()
    for u, f in sorted(free, key=lambda x: (x[1]["file"], x[1]["line"])):
        nm = mname(f["name"])
        if "operator" in nm:
            continue
        head, sig = signature(f, T, None)
        key = sig_key(nm, f)
        if key in sigs:
            continue
        sigs.add(key)
        note(u, f, nm, None, head, sig)
        out += [f"def {nm}{sig}:", f'{INDENT}raise Error("not ported: {fid(u)}")', ""]
    for u, e in enums.items():
        index["structs"][mname(e["name"])] = emit_enum(e)
    json.dump(index, open(os.path.join(B, "skeleton_index.json"), "w"), indent=0)
    prelude = ["# Placeholders for types whose Mojo translation does not exist yet (glossary, third party).", ""]
    # glibc 2.39 libm, translated (glossary/libm): bodies call libm_<name>, bound here
    LIBM_SIGS = {"fabs": "x: Float64", "acos": "x: Float64", "asin": "x: Float64", "atan": "x: Float64",
                 "atan2": "x: Float64, y: Float64", "ceil": "x: Float64", "cos": "x: Float64", "erf": "x: Float64",
                 "erfc": "x: Float64", "exp": "x: Float64", "expm1": "x: Float64", "floor": "x: Float64",
                 "fma": "x: Float64, y: Float64, z: Float64", "fmax": "x: Float64, y: Float64",
                 "fmin": "x: Float64, y: Float64", "fmod": "x: Float64, y: Float64", "ldexp": "x: Float64, y: Int32",
                 "log": "x: Float64", "log10": "x: Float64", "log1p": "x: Float64", "nextafter": "x: Float64, y: Float64",
                 "pow": "x: Float64, y: Float64", "remainder": "x: Float64, y: Float64", "round": "x: Float64",
                 "sin": "x: Float64", "sqrt": "x: Float64", "tan": "x: Float64", "tanh": "x: Float64"}
    prelude += ["from . import libm", ""]
    for f, a in LIBM_SIGS.items():
        names = [p.split(":")[0] for p in a.split(", ")]
        prelude += [f"def libm_{f}({a}) -> Float64:", f"    return libm.{f}({', '.join(names)})", ""]
    prelude += ["def libm_lround(x: Float64) -> Int64:", "    return libm.lround(x)", "",
                "def libm_frexp(x: Float64, mut e: Int32) -> Float64:", "    var r = libm.frexp(x)", "    e = r[1]", "    return r[0]", ""]
    # ObjexxFCL, translated (glossary/objexx): its real types replace the placeholders of the same name
    for name, mod in REAL_OBJEXX.items():
        prelude += [f"from .objexx.{mod} import {name}"]
    # min/max with ObjexxFCL operand order (a < b ? a : b): Mojo builtins differ on NaN (F6246)
    prelude += ["from .objexx.Fmath import min_, max_", ""]
    for name, n in sorted(T.placeholders.items()):
        if name in REAL_OBJEXX:
            continue
        params = "[" + ", ".join(f"T{i}: AnyType = NoneType" for i in range(n)) + "]" if n else ""
        prelude += [f"struct {name}{params}(Copyable, Defaultable, Movable):", f"{INDENT}def __init__(out self):",
                    f"{INDENT * 2}pass", ""]
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, "ep.mojo"), "w").write("\n".join(out) + "\n")
    open(os.path.join(OUT, "prelude.mojo"), "w").write("\n".join(prelude) + "\n")
    open(os.path.join(OUT, "main.mojo"), "w").write("from ep import *\n\n\ndef main():\n    pass\n")
    print("constants and defaults:", dict(STATS))
    print(f"enums {len(enums)}, records {len(set(names_used))}, free functions {len(sigs)}, "
          f"placeholders {len(T.placeholders)}, unmapped C++ types {len(T.unmapped)}: {T.unmapped.most_common(8)}")
    if "--build" in sys.argv:
        # `mojo build` elaborates only what main reaches; `mojo package` type-checks every declaration.
        pkg = os.path.join(OUT, "pkg", "ep")
        os.makedirs(pkg, exist_ok=True)
        open(os.path.join(pkg, "__init__.mojo"), "w").write(
            "\n".join(out).replace("from prelude import *", "from .prelude import *") + "\n")
        open(os.path.join(pkg, "prelude.mojo"), "w").write("\n".join(prelude) + "\n")
        glossary = os.path.join(HERE, "glossary", "libm")
        for name in ("libm.mojo", "tables.mojo"):
            text = open(os.path.join(glossary, name)).read()
            text = re.sub(r"^from tables import", "from .tables import", text, flags=re.M)
            open(os.path.join(pkg, name), "w").write(text)
        ox = os.path.join(pkg, "objexx")
        shutil.rmtree(ox, ignore_errors=True)
        shutil.copytree(os.path.join(HERE, "glossary", "objexx", "objexx"), ox)
        r = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "package",
                            pkg, "-o", os.path.join(OUT, "pkg", "ep.mojoc")], capture_output=True, text=True)
        errs = [l for l in (r.stdout + r.stderr).splitlines() if " error: " in l]
        open(os.path.join(OUT, "build.log"), "w").write(r.stdout + r.stderr)
        print(f"build exit {r.returncode}, {len(errs)} errors")
        # build-guided pruning: a constant, field initialiser or default the compiler rejects is left
        # to the swarm (listed in skeleton_untranslated.json), and the skeleton is generated again
        src = open(os.path.join(pkg, "__init__.mojo")).read().splitlines()
        added = 0
        for e in errs:
            m = re.match(r"^(.+?):(\d+):\d+: error:", e)
            if not m or not m.group(1).endswith("__init__.mojo"):
                continue
            ln = int(m.group(2))
            line = src[ln - 1] if ln <= len(src) else ""
            g = re.match(r"^comptime (\w+):", line)
            fi = re.match(r"^\s+self\.(\w+) = ", line)
            if g and g.group(1) not in PRUNE["globals"]:
                PRUNE["globals"].append(g.group(1))
                added += 1
            elif fi:
                k = ln - 1
                while k > 0 and not src[k].startswith("struct "):
                    k -= 1
                key = f"{re.match(r'struct (\w+)', src[k]).group(1)}.{fi.group(1)}"
                if key not in PRUNE["field_inits"]:
                    PRUNE["field_inits"].append(key)
                    added += 1
            elif re.match(r"^\s*def ", line) and " = " in line:
                stub = next((s for s in src[ln:ln + 3] if "not ported:" in s), "")
                f_id = re.search(r"not ported: (F\d+)", stub)
                cpp = index["functions"].get(f_id.group(1), {}).get("cpp") if f_id else None
                if cpp and cpp not in PRUNE["defaults"]:
                    PRUNE["defaults"].append(cpp)
                    added += 1
        json.dump(PRUNE, open(PRUNE_PATH, "w"), indent=0)
        json.dump(UNTRANSLATED, open(os.path.join(B, "skeleton_untranslated.json"), "w"), indent=0)
        rounds = int(os.environ.get("SKEL_PRUNE_ROUND", "0"))
        if added and rounds < 8:
            print(f"pruned {added} initialisers/defaults the compiler rejected; generating again")
            os.environ["SKEL_PRUNE_ROUND"] = str(rounds + 1)
            os.execv(sys.executable, [sys.executable, os.path.abspath(__file__), "--build"])
        kinds = collections.Counter(re.sub(r"'[^']*'", "'X'", e.split(" error: ", 1)[1])[:90] for e in errs)
        for k, n in kinds.most_common(25):
            ex = next(e for e in errs if re.sub(r"'[^']*'", "'X'", e.split(" error: ", 1)[1])[:90] == k)
            print(f"  {n:5d} {k}\n         e.g. {ex.split(' error: ', 1)[1][:150]}")


if __name__ == "__main__":
    main()
