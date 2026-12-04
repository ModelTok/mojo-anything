"""Replays recorded C++ calls (RECORDING.md) on the filled Mojo bodies and compares bit for bit.

    python3 evolve/whole/replay.py [--ids F1,F2] [--limit N] [--cases-per-fn 8] [--bodies B.json] [--out DIR]

1. `.build/replay/pkg/ep`: the skeleton package with every stored body (bodies.json) spliced in.
2. `.build/replay/codec`: loaders/dumpers (replaygen.Gen) for every type a case needs.
3. `.build/replay/drv/main.mojo`: per function `run_<F>(case) -> after`: a fresh EnergyPlusData,
   state_before loaded into the module structs, arguments and `this` decoded, the call, then the
   result, `this`, the mutable arguments and the recorded state keys dumped.
4. The driver runs over each function's usable cases; Python compares the dump with the recording:
   doubles by bits (`$num` markers included), integers, bools and strings exactly. `$ptr` and
   `$opaque` values and fields the codec does not carry are not compared (counted, never claimed).
Writes `.build/replay/result.json`: per function pass / fail (first differing path) / blocked (the
failing cases only reach a stub it calls) / crash / skip (why).
"""
import collections, fcntl, json, math, os, re, shutil, struct, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, ".build")
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
R = os.path.join(B, "replay")
sys.path.insert(0, HERE)
import fill, replaygen  # noqa: E402


def params_of(decl):
    """[(convention, name, type)] of a skeleton declaration, `self` included as ('mut'|'', 'self', None)."""
    inner = decl[decl.index("(") + 1:decl.rindex(")")]
    out = []
    for p in replaygen.split_top(inner):
        p = p.split("=")[0].strip()
        m = re.match(r"(?:(mut|var|ref|out|deinit)\s+)?(\w+)(?::\s*(.+))?$", p)
        if m:
            out.append((m.group(1) or "", m.group(2), m.group(3).strip() if m.group(3) else None))
    return out


def ret_of(decl):
    m = re.search(r"->\s*(.+?):\s*$", decl.strip())
    return m.group(1).strip() if m else None


class StateMap:
    """`<C++ module struct>::<field>` -> (EnergyPlusData field, struct, Mojo field, Mojo type)."""

    def __init__(self, idx):
        self.m = {}
        self.all = []  # (EnergyPlusData field, struct) of every module struct the C++ constructor allocates
        for _, ef, et, _ in idx["fields"].get("EnergyPlusData", []):
            h, a = replaygen.head_args(et)
            if h != "Optional" or not a:
                continue
            h2, a2 = replaygen.head_args(a[0])
            if h2 != "OwnedPointer":
                continue
            s = a2[0]
            self.all.append((ef, s))
            cpp = idx["cpp_of"].get(s)
            for c, fm, ft, _ in idx["fields"].get(s, []):
                self.m[f"{cpp}::{c}"] = (ef, s, fm, ft)


def usable(fid, limit):
    p = os.path.join(B, "rec", "cases", fid + ".jsonl")
    out = []
    if os.path.exists(p):
        for l in open(p):
            if '"too_big"' in l[:200] or '"rec_error"' in l[:200]:
                continue
            out.append(l)
            if len(out) >= limit:
                break
    return out


def gen_fn(fid, fn, cases, g, sm):
    """Mojo source of run_<fid>, or (None, why)."""
    decl = fn["decl"].strip().splitlines()[-1]
    ps = params_of(decl)
    ret = ret_of(decl)
    static = "@staticmethod" in fn["decl"]
    owner = fn["owner"]
    name = fn["mojo"].split(".")[-1]
    keys = sorted({k for l in cases for k in json.loads(l).get("state_before", {})})
    # every module struct allocated, as EnergyPlusData's C++ constructor does; recorded keys loaded over it
    lines = [f"def run_{fid}(c: Value) raises -> Value:", "    ref co = c.object()", "    var st = fresh_state()"]
    for k in keys:
        if k not in sm.m:
            continue
        ef, s, fm, ft = sm.m[k]
        if not g.ok(ft):
            continue
        lines.append(f'    if "{k}" in co["state_before"].object():')
        lines.append(f'        ld_{g.tag(ft)}(st.{ef}.value()[].{fm}, co["state_before"].object()["{k}"])')
    args, call_args, dumps = [], [], []
    i = 0
    for conv, pn, pt in ps:
        if pn == "self":
            continue
        if pt == "EnergyPlusData":
            call_args.append("st")
            i += 1
            continue
        if not g.ok(pt):
            return None, f"parameter type not carried: {pt}"
        v = f"a{i}"
        lines.append(f"    var {v} = {g.default(pt)}")
        lines.append(f'    ld_{g.tag(pt)}({v}, co["args_before"].array()[{i}])')
        call_args.append(f"{v}^" if conv == "var" else v)
        if conv == "mut":
            dumps.append((i, v, pt))
        i += 1
    callee = name
    if owner and not static:
        if not g.ok(owner):
            return None, f"owner not carried: {owner}"
        lines.append(f"    var this = {owner}()")
        lines.append(f'    ld_{g.tag(owner)}(this, co["this_before"])')
        callee = f"this.{name}"
    elif owner:
        callee = f"{owner}.{name}"
    if ret and ret != "None" and not g.ok(ret):
        return None, f"result type not carried: {ret}"
    lines.append("    var out = Object()")
    lines.append("    try:")
    call = f"{callee}({', '.join(call_args)})"
    if ret and ret != "None":
        lines.append(f"        var r = {call}")
        lines.append(f'        out["ret"] = du_{g.tag(ret)}(r)')
    else:
        lines.append(f"        {call}")
    lines.append('        out["raised"] = Value(None)')
    lines.append("    except e:")
    lines.append('        out["raised"] = Value(String(e))')
    if owner and not static:
        lines.append(f'    out["this_after"] = du_{g.tag(owner)}(this)')
    lines.append("    var aa = Object()")
    for i2, v, pt in dumps:
        lines.append(f'    aa["{i2}"] = du_{g.tag(pt)}({v})')
    lines.append('    out["args_after"] = Value(aa^)')
    lines.append("    var sa = Object()")
    for k in keys:
        if k in sm.m and g.ok(sm.m[k][3]):
            ef, s, fm, ft = sm.m[k]
            lines.append(f'    sa["{k}"] = du_{g.tag(ft)}(st.{ef}.value()[].{fm})')
    lines.append('    out["state_after"] = Value(sa^)')
    lines.append("    return Value(out^)")
    return "\n".join(lines), None


# ---- comparison -------------------------------------------------------------------------------

def num(v):
    """A JSON number or $num marker as float bits, or None when v is not a number."""
    if isinstance(v, bool):
        return None
    if isinstance(v, (int, float)):
        return struct.unpack("<Q", struct.pack("<d", float(v)))[0]
    if isinstance(v, dict) and "$num" in v:
        if "bits" in v:
            return int(v["bits"], 16)
        x = {"NaN": math.nan, "Infinity": math.inf, "-Infinity": -math.inf, "-0": -0.0}[v["$num"]]
        b = struct.unpack("<Q", struct.pack("<d", x))[0]
        return "nan" if v["$num"] == "NaN" else b
    return None


def diff(exp, act, path, stats):
    """The first differing path, or None. Uncomparable values ($ptr, $opaque, missing in act) count."""
    if isinstance(exp, dict) and ("$ptr" in exp or "$opaque" in exp):
        stats["not compared ($ptr/$opaque)"] += 1
        return None
    if act is None and exp is not None and not isinstance(exp, (int, float, str, bool)):
        stats["not carried"] += 1
        return None
    ne, na = num(exp), num(act)
    if ne is not None or na is not None:
        if isinstance(exp, int) and not isinstance(exp, bool) and isinstance(act, int) and not isinstance(act, bool):
            return None if exp == act else f"{path}: {exp} != {act}"
        if ne == "nan" or na == "nan":
            return None if ne == na or (ne == "nan" and isinstance(na, int) and math.isnan(struct.unpack('<d', struct.pack('<Q', na))[0])) else f"{path}: {exp} != {act}"
        return None if ne == na else f"{path}: {exp!r} != {act!r}"
    if isinstance(exp, dict):
        if not isinstance(act, dict):
            return f"{path}: object != {type(act).__name__}"
        for k, v in exp.items():
            if k not in act:
                stats["not carried"] += 1
                continue
            d = diff(v, act[k], f"{path}.{k}", stats)
            if d:
                return d
        return None
    if isinstance(exp, list):
        if not isinstance(act, list) or len(exp) != len(act):
            return f"{path}: list of {len(exp)} != {len(act) if isinstance(act, list) else type(act).__name__}"
        for j, (x, y) in enumerate(zip(exp, act)):
            d = diff(x, y, f"{path}[{j}]", stats)
            if d:
                return d
        return None
    return None if exp == act else f"{path}: {exp!r} != {act!r}"


def compare(rec, out, fn, stats):
    if (rec.get("raised") is None) != (out.get("raised") is None):
        return f"raised: {rec.get('raised')!r} vs {out.get('raised')!r}"
    if rec.get("raised") is not None:
        return None  # both raised; messages are not compared yet
    for k in ("ret", "this_after"):
        if k in out:
            d = diff(rec.get(k), out[k], k, stats)
            if d:
                return d
    for i, v in out.get("args_after", {}).items():
        d = diff(rec["args_after"][int(i)], v, f"args_after[{i}]", stats)
        if d:
            return d
    for k, v in out.get("state_after", {}).items():
        d = diff(rec.get("state_after", {}).get(k), v, f"state_after[{k}]", stats)
        if d:
            return d
    return None


def main():
    a = sys.argv
    opt = lambda k, d: a[a.index(k) + 1] if k in a else d
    # a driver build takes 5 to 13 GB: one replay at a time, whoever starts it
    lock = open(os.path.join(B, "replay.lock"), "w")
    fcntl.flock(lock, fcntl.LOCK_EX)
    per = int(opt("--cases-per-fn", "8"))
    idx = json.load(open(os.path.join(B, "skeleton_index.json")))
    store = json.load(open(os.path.join(B, "bodies.json")))
    if "--bodies" in a:  # an experiment: bodies from a fill run (--no-store) replace the stored ones
        store.update(json.load(open(opt("--bodies", ""))))
    if "--out" in a:  # keep an experiment apart from .build/replay
        globals()["R"] = os.path.abspath(opt("--out", ""))
    mutated = set()
    if "--mutate" in a:  # negative control on the replayed functions only; applied after they are chosen
        globals()["R"] = R + "-mutate"
    ids = [x for x in opt("--ids", "").split(",") if x] or sorted(store, key=lambda k: int(k[1:]))
    # 2-3. codec and driver
    g, sm = replaygen.Gen(idx), StateMap(idx)
    for s in sorted(idx["fields"]):
        g.ok(s)
    fns, skips, cases_of = [], {}, {}
    for k in ids:
        if k not in store:
            skips[k] = "no stored body"
            continue
        cs = usable(k, per)
        if not cs:
            skips[k] = "no usable recorded case"
            continue
        src_fn, why = gen_fn(k, idx["functions"][k], cs, g, sm)
        if src_fn is None:
            skips[k] = why
            continue
        fns.append((k, src_fn))
        cases_of[k] = cs
        if len(fns) >= int(opt("--limit", "100000")):
            break
    if "--mutate" in a:
        # one type-preserving flip per replayed body (comparisons and booleans: the mutant still
        # compiles); a mutant must fail wherever a recorded case reaches the flipped line
        for k in cases_of:
            text = "\n".join(store[k]["body"])
            for x, y in ((" < ", " >= "), (" > ", " <= "), (" <= ", " > "), (" >= ", " < "),
                         (" == ", " != "), (" != ", " == "), (r"\bTrue\b", "False"), (r"\bFalse\b", "True")):
                pat = x if x.startswith("\\b") else re.escape(x)
                if re.search(pat, text):
                    store[k]["body"] = re.sub(pat, y, text, count=1).split("\n")
                    mutated.add(k)
                    break
    # 1. the filled package
    pkg = os.path.join(R, "pkg", "ep")
    shutil.rmtree(os.path.join(R, "pkg"), ignore_errors=True)
    shutil.copytree(os.path.join(B, "skeleton", "pkg", "ep"), pkg)
    src = open(os.path.join(pkg, "__init__.mojo")).read()
    src, _ = fill.splice(src, {k: v["body"] for k, v in store.items()}, idx)
    open(os.path.join(pkg, "__init__.mojo"), "w").write(src)
    codec = os.path.join(R, "codec")
    os.makedirs(codec, exist_ok=True)
    head = ("# Generated by evolve/whole/replay.py (replaygen.Gen). Do not edit.\n"
            "from emberjson import Value, Object, Array as JArray\n"
            "from .json import as_float, json_float, json_int, json_uint, json_string, json_bool, json_array\n"
            "from ep import *\nfrom ep.objexx.IndexRange import IndexRange\n\n")
    open(os.path.join(codec, "codec.mojo"), "w").write(head + "\n\n".join(g.defs))
    shutil.copy(os.path.join(REPO, "src", "mojo", "json.mojo"), os.path.join(codec, "json.mojo"))
    open(os.path.join(codec, "__init__.mojo"), "w").write("")
    drv = os.path.join(R, "drv")
    os.makedirs(drv, exist_ok=True)
    disp = "\n".join(f'    {"if" if i == 0 else "elif"} f == "{k}":\n        return run_{k}(c)' for i, (k, _) in enumerate(fns))
    main_src = ("# Generated by evolve/whole/replay.py. Do not edit.\n"
                "from std.sys import argv\nfrom std.memory import OwnedPointer\n"
                "from emberjson import Value, Object, Array as JArray, to_json\n"
                "from codec.json import parse_json\nfrom codec.codec import *\nfrom ep import *\n\n\n"
                + "def fresh_state() -> EnergyPlusData:\n    var st = EnergyPlusData()\n"
                + "".join(f"    st.{ef} = OwnedPointer({s}())\n" for ef, s in sm.all)
                + "    return st^\n\n\n"
                + "\n\n\n".join(s for _, s in fns)
                + "\n\n\ndef dispatch(f: String, c: Value) raises -> Value:\n" + (disp or "    pass") +
                '\n    raise Error("no replay for " + f)\n\n\n'
                "def main() raises:\n    var args = argv()\n    var text: String\n    with open(String(args[1]), \"r\") as fh:\n"
                "        text = fh.read()\n    for line in text.split(\"\\n\"):\n        if line.byte_length() == 0:\n"
                "            continue\n        var c = parse_json(String(line))\n        var f = c.object()[\"f\"].string()\n"
                "        try:\n            print(to_json(dispatch(f, c)))\n        except e:\n"
                "            print('{\"driver_error\": ' + to_json(Value(String(e))) + '}')\n")
    open(os.path.join(drv, "main.mojo"), "w").write(main_src)
    print(f"{len(fns)} functions to replay, {len(skips)} skipped: "
          f"{collections.Counter(v.split(':')[0] for v in skips.values()).most_common()}")
    exe = os.path.join(drv, "replay")
    r = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build",
                        "--fp-mode", "contract=off", "-I", os.path.join(R, "pkg"), "-I", R, os.path.join(drv, "main.mojo"),
                        "-o", exe], capture_output=True, text=True)
    open(os.path.join(R, "build.log"), "w").write(r.stdout + r.stderr)
    errs = [l for l in (r.stdout + r.stderr).splitlines() if " error: " in l]
    if r.returncode != 0:
        print(f"driver build failed: {len(errs)} errors (replay/build.log)")
        for e in errs[:15]:
            print("  ", e[-220:])
        return
    # 4. run and compare
    stats, res = collections.Counter(), {}
    for k, cs in cases_of.items():
        inp = os.path.join(drv, f"in-{k}.jsonl")
        open(inp, "w").write("".join(cs))
        # fresh_state() builds every module struct on the stack: 8 MB overflows (SIGSEGV), so 1 GB
        p = subprocess.run([exe, inp], capture_output=True, text=True, timeout=600,
                           preexec_fn=lambda: __import__("resource").setrlimit(
                               __import__("resource").RLIMIT_STACK, (1 << 30, 1 << 30)))
        outs = [l for l in p.stdout.splitlines() if l.startswith("{")]
        if p.returncode != 0 or len(outs) != len(cs):
            why = next((l.strip() for l in (p.stderr + p.stdout).splitlines() if "Assert Error" in l or "ABORT" in l), "")
            res[k] = {"status": "crash", "rc": p.returncode, "why": why[-300:], "detail": (p.stderr or p.stdout)[-400:]}
            continue
        fails = []
        for l, o in zip(cs, outs):
            oj = json.loads(o)
            if "driver_error" in oj:
                fails.append("driver: " + oj["driver_error"][:200])
                continue
            d = compare(json.loads(l), oj, idx["functions"][k], stats)
            if d:
                fails.append(d[:300])
        # blocked: every case that fails stops in a stub the body calls, which says nothing about the body itself
        blocked = fails and all("not ported: " in x for x in fails)
        res[k] = {"status": "pass" if not fails else "blocked" if blocked else "fail", "cases": len(cs), "failed": len(fails), "first": fails[:2]}
    for k, why in skips.items():
        res[k] = {"status": "skip", "why": why}
    c = collections.Counter(v["status"] for v in res.values())
    if mutated:
        m = collections.Counter(res[k]["status"] for k in res if k in mutated)
        print(f"mutation control: of {sum(m.values())} replayed functions with a flipped operator: {dict(m)}")
    json.dump({"summary": dict(c), "not_compared": dict(stats), "functions": res},
              open(os.path.join(R, "result.json"), "w"), indent=1)
    print(f"replay: {dict(c)}; not compared: {dict(stats)}")


if __name__ == "__main__":
    main()
