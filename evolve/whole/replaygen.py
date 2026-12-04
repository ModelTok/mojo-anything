"""Generates the Mojo side of RECORDING.md: a loader `ld_<tag>(mut d: T, v: Value)` and a dumper
`du_<tag>(d: T) -> Value` for every skeleton type a recorded value can have, from
`.build/skeleton_index.json` (`fields`, `structs`). Writes `.build/replay/codec/codec.mojo` and
`json.mojo`, and checks the codec with `mojo package` against the skeleton package.

Types a recording cannot carry yet (raw pointers, placeholders for untranslated libraries, maps)
are neither loaded nor dumped; `codec_coverage.json` counts the fields left out, so a replay never
claims to compare what it skipped.

    python3 evolve/whole/replaygen.py [--check]
"""
import collections, json, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, ".build")
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(B, "replay", "codec")
PRIM_INT = {"Int8": (-128, 127), "Int16": (-32768, 32767), "Int32": (-2147483648, 2147483647),
            "Int64": (-9223372036854775808, 9223372036854775807), "Int": (-9223372036854775808, 9223372036854775807)}
PRIM_UINT = {"UInt8": 255, "UInt16": 65535, "UInt32": 4294967295, "UInt64": 18446744073709551615}


def split_top(s):
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch == "[":
            depth += 1
        elif ch == "]":
            depth -= 1
        if ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def head_args(t):
    m = re.fullmatch(r"(\w+)\[(.*)\]", t.strip())
    return (m.group(1), split_top(m.group(2))) if m else (t.strip(), [])


class Gen:
    def __init__(self, idx):
        self.fields = idx["fields"]
        self.enums = {n: re.search(r"var value: (\w+)", s).group(1)
                      for n, s in idx["structs"].items() if '"""C++ enum' in s}
        self.done, self.defs, self.skipped = {}, [], collections.Counter()

    def tag(self, t):
        return re.sub(r"\W+", "_", t).strip("_")

    def default(self, t):
        if t in ("Float64", "Float32"):
            return f"{t}(0)"
        if t in PRIM_INT or t in PRIM_UINT:
            return f"{t}(0)"
        if t == "Bool":
            return "False"
        if t == "String":
            return 'String("")'
        return f"{t}()"

    def ok(self, t):
        """Whether values of Mojo type t can be loaded and dumped; generates their functions."""
        if t in self.done:
            return self.done[t]
        self.done[t] = True  # recursion guard (records holding themselves through OwnedPointer)
        r = self._gen(t)
        self.done[t] = r
        if not r:
            self.skipped[t] += 1
        return r

    def _gen(self, t):
        g, d = self.tag(t), self.defs
        h, args = head_args(t)
        if t in ("Float64", "Float32"):
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n    d = {t}(as_float(v))\n\n"
                     f"def du_{g}(d: {t}) -> Value:\n    return json_float(Float64(d))\n")
        elif t in PRIM_INT:
            lo, hi = PRIM_INT[t]
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n    d = {t}(json_int(v, {lo}, {hi}))\n\n"
                     f"def du_{g}(d: {t}) -> Value:\n    return Value(Int64(d))\n")
        elif t in PRIM_UINT:
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n    d = {t}(json_uint(v, {PRIM_UINT[t]}))\n\n"
                     f"def du_{g}(d: {t}) -> Value:\n    return Value(UInt64(d))\n")
        elif t == "Bool":
            d.append(f"def ld_{g}(mut d: Bool, v: Value) raises:\n    d = json_bool(v)\n\n"
                     f"def du_{g}(d: Bool) -> Value:\n    return Value(d)\n")
        elif t == "String":
            d.append(f"def ld_{g}(mut d: String, v: Value) raises:\n    d = json_string(v)\n\n"
                     f"def du_{g}(d: String) -> Value:\n    return Value(d)\n")
        elif t in self.enums:
            u = self.enums[t]
            lo, hi = PRIM_INT.get(u, (0, PRIM_UINT.get(u, 0)))
            rd = f"json_int(v, {lo}, {hi})" if u in PRIM_INT else f"json_uint(v, {hi})"
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n    d = {t}({u}({rd}))\n\n"
                     f"def du_{g}(d: {t}) -> Value:\n    return Value(Int64(d.value))\n")
        elif h == "List" and len(args) == 1 and self.ok(args[0]):
            e = args[0]
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n    json_array(v)\n    d = {t}()\n"
                     f"    for item in v.array():\n        var e = {self.default(e)}\n        ld_{self.tag(e)}(e, item)\n"
                     f"        d.append(e^)\n\n"
                     # indexed, not `for ref e in d`: List iteration needs Copyable elements (Optional[OwnedPointer])
                     f"def du_{g}(d: {t}) raises -> Value:\n    var a = JArray()\n    for i in range(len(d)):\n"
                     f"        a.append(du_{self.tag(e)}(d[i]))\n    return Value(a^)\n")
        elif h == "Array" and len(args) == 2 and self.ok(args[0]):
            e = args[0]
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n    json_array(v)\n    var i = 0\n"
                     f"    for item in v.array():\n        ld_{self.tag(e)}(d[i], item)\n        i += 1\n\n"
                     f"def du_{g}(d: {t}) raises -> Value:\n    var a = JArray()\n    for i in range(len(d)):\n"
                     f"        a.append(du_{self.tag(e)}(d[i]))\n    return Value(a^)\n")
        elif h in ("Array1D", "Array2D", "Array3D") and len(args) == 1 and self.ok(args[0]):
            n, e = int(h[5]), args[0]
            # RECORDING.md: {"l": [...], "u": [...], "a": [... column-major]}; the first index runs fastest
            ix = ", ".join(f"i{k}" for k in range(1, n + 1))
            dims = ", ".join(f"IndexRange(lo[{k}], hi[{k}])" for k in range(n))
            loops, pad = "", "    "
            for k in range(n, 0, -1):
                loops += f"{pad}for i{k} in range(lo[{k - 1}], hi[{k - 1}] + 1):\n"
                pad += "    "
            d.append(
                f"def ld_{g}(mut d: {t}, v: Value) raises:\n    ref o = v.object()\n    var lo = List[Int]()\n"
                f"    var hi = List[Int]()\n    for x in o[\"l\"].array():\n        lo.append(Int(json_int(x, -(1 << 62), 1 << 62)))\n"
                f"    for x in o[\"u\"].array():\n        hi.append(Int(json_int(x, -(1 << 62), 1 << 62)))\n"
                f"    if len(lo) == 0:\n        _ = d.deallocate()\n        return\n    _ = d.dimension({dims})\n"
                f"    ref a = o[\"a\"].array()\n    var k = 0\n{loops}{pad}ld_{self.tag(e)}(d[{ix}], a[k])\n{pad}k += 1\n\n"
                f"def du_{g}(d: {t}) raises -> Value:\n    var o = Object()\n    var l = JArray()\n    var u = JArray()\n"
                f"    var a = JArray()\n    if d.allocated():\n"
                + "".join(f"        l.append(Value(Int64(d.l{k}())))\n        u.append(Value(Int64(d.u{k}())))\n"
                          for k in range(1, n + 1))
                + "".join(f"{'    ' * (n - k + 2)}for i{k} in range(d.l{k}(), d.u{k}() + 1):\n" for k in range(n, 0, -1))
                + f"{'    ' * (n + 2)}a.append(du_{self.tag(e)}(d[{ix}]))\n"
                f"    o[\"l\"] = Value(l^)\n    o[\"u\"] = Value(u^)\n    o[\"a\"] = Value(a^)\n    return Value(o^)\n")
        elif h == "Optional" and len(args) == 1 and head_args(args[0])[0] in ("OwnedPointer", "ArcPointer"):
            p, inner = head_args(args[0])[0], head_args(args[0])[1][0]
            if not self.ok(inner):
                return False
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n    if v.is_null():\n        d = None\n        return\n"
                     f"    var x = {self.default(inner)}\n    ld_{self.tag(inner)}(x, v)\n    d = {p}(x^)\n\n"
                     f"def du_{g}(d: {t}) raises -> Value:\n    if not d:\n        return Value(None)\n"
                     f"    return du_{self.tag(inner)}(d.value()[])\n")
        elif t in self.fields:
            fl = [(c, m, ft) for c, m, ft, _ in self.fields[t] if self.ok(ft)]
            skipped = [m for c, m, ft, _ in self.fields[t] if not self.ok(ft)]
            body_l = "".join(f"    if \"{c}\" in o:\n        ld_{self.tag(ft)}(d.{m}, o[\"{c}\"])\n" for c, m, ft in fl)
            body_d = "".join(f"    o[\"{c}\"] = du_{self.tag(ft)}(d.{m})\n" for c, m, ft in fl)
            note = f"    # not carried: {', '.join(skipped)}\n" if skipped else ""
            d.append(f"def ld_{g}(mut d: {t}, v: Value) raises:\n{note}    ref o = v.object()\n{body_l or '    _ = o' + chr(10)}\n"
                     f"def du_{g}(d: {t}) raises -> Value:\n    var o = Object()\n{body_d}    return Value(o^)\n")
        else:
            return False
        return True


def main():
    idx = json.load(open(os.path.join(B, "skeleton_index.json")))
    g = Gen(idx)
    for s in sorted(idx["fields"]):
        g.ok(s)
    os.makedirs(OUT, exist_ok=True)
    head = ("# Generated by evolve/whole/replaygen.py from the skeleton index: RECORDING.md values to and from\n"
            "# skeleton types. Do not edit.\n"
            "from emberjson import Value, Object, Array as JArray\n"
            "from .json import as_float, json_float, json_int, json_uint, json_string, json_bool, json_array\n"
            "from ep import *\nfrom ep.objexx.IndexRange import IndexRange\n\n")
    open(os.path.join(OUT, "codec.mojo"), "w").write(head + "\n\n".join(g.defs))
    shutil.copy(os.path.join(REPO, "src", "mojo", "json.mojo"), os.path.join(OUT, "json.mojo"))
    open(os.path.join(OUT, "__init__.mojo"), "w").write("")
    total = sum(len(v) for v in idx["fields"].values())
    left = sum(1 for v in idx["fields"].values() for _, _, ft, _ in v if not g.done.get(ft))
    cov = {"types_generated": sum(1 for v in g.done.values() if v), "fields": total, "fields_not_carried": left,
           "types_not_carried": g.skipped.most_common(60)}
    json.dump(cov, open(os.path.join(B, "replay", "codec_coverage.json"), "w"), indent=1)
    print(f"{cov['types_generated']} types, fields carried {total - left}/{total}; "
          f"most common left out: {g.skipped.most_common(6)}")
    if "--check" in sys.argv:
        pkg = os.path.join(B, "skeleton", "pkg")
        r = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "package",
                            OUT, "-I", pkg, "-o", os.path.join(B, "replay", "codec.mojoc")], capture_output=True, text=True)
        log = r.stdout + r.stderr
        open(os.path.join(B, "replay", "codec_build.log"), "w").write(log)
        errs = [l for l in log.splitlines() if " error: " in l]
        print(f"codec build exit {r.returncode}, {len(errs)} errors")
        kinds = collections.Counter(re.sub(r"'[^']*'", "'X'", e.split(" error: ", 1)[1])[:90] for e in errs)
        for k, n in kinds.most_common(12):
            print(f"  {n:5d} {k}")


if __name__ == "__main__":
    main()
