"""Judge a slice's Mojo chunks against the recorded C++ (swarm benchmark, Task 3).

judge(slice, chunk_files) -> {"isolated": {fn: [passed, total]}, "glued": {fn: [passed, total]},
                              "swapped": [ids], "build_errors": {id: str}, "entry": [passed, total],
                              "fails": {fn: [first failing cases]}}

`chunk_files` maps a function id to its Mojo text (one whole `def`, imports allowed); a function
without one keeps the contract's stub, which raises "not ported".

- Isolated: per function, the module is the contract with this function's chunk and, for each
  function it calls, a replay stub: generated Mojo that matches the arguments (and the object and
  state) against the calls this function made in its recorded cases and returns what the C++
  returned, setting out-arguments, fields and state as the C++ left them. A function-typed argument
  is matched by evaluating it at the first point the C++ evaluated it. So a function is judged on
  its own logic, whatever its callees' chunks do.
- Glued: every chunk at once. When the module does not build, each chunk an error line falls in
  (or whose cases' driver code the error is in) is swapped for its replay stub and the build is
  retried; swapped chunks count as failed.

A case passes when the result, every out-argument the C++ changed, the object's fields and the
state agree; floats agree when equal (NaN with NaN, -0 only with -0). When the C++ raised, the port
must raise (the message is not compared). Every case runs in a driver process that restarts after
a crash or a hang, so one case cannot take others down.
"""
import concurrent.futures as cf, json, math, os, re, shutil, subprocess, sys, tempfile

SW = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(SW))
JSON_MOJO = os.path.join(REPO, "src", "mojo", "json.mojo")
RT_MOJO = os.path.join(SW, "rec", "swarm_rt.mojo")
sys.path.insert(0, SW)
import contract as C  # noqa: E402

BUILD_WORKERS = int(os.environ.get("SWARM_BUILD_WORKERS", "6"))
RUN_TIMEOUT = 60


# ---------------------------------------------------------------- building and running

def mojo_build(files, main="driver.mojo", timeout=900):
    """Builds `files` ({name: text}) in a scratch folder; returns (exe or None, stderr, folder)."""
    work = tempfile.mkdtemp(prefix="swarm-judge-")
    for n, t in files.items():
        open(os.path.join(work, n), "w", encoding="utf-8").write(t)
    shutil.copy(JSON_MOJO, os.path.join(work, "json.mojo"))
    shutil.copy(RT_MOJO, os.path.join(work, "swarm_rt.mojo"))
    exe = os.path.join(work, "drv")
    for attempt in range(2):  # a timeout is the machine's, not the chunk's: one retry before it counts
        try:
            b = subprocess.run(["pixi", "run", "--manifest-path", os.path.join(REPO, "pixi.toml"), "mojo", "build", "--Werror",
                                "--fp-mode", "contract=off", "-I", work, os.path.join(work, main), "-o", exe],
                               capture_output=True, text=True, timeout=timeout, stdin=subprocess.DEVNULL)
            break
        except subprocess.TimeoutExpired:
            if attempt:
                return None, f"judge: mojo build timed out twice after {timeout} s", work
    return (exe if b.returncode == 0 else None), b.stderr, work


def build_check(name):
    """None when the slice's contract.mojo builds on its own, else the compiler's errors."""
    contract = open(os.path.join(SW, "slices", name, "contract.mojo"), encoding="utf-8").read()
    exe, err, work = mojo_build({"module.mojo": contract, "driver.mojo": "import module\n\n\ndef main():\n    pass\n"})
    shutil.rmtree(work, ignore_errors=True)
    return None if exe else err


def run_cases(exe, n):
    """{case index: decoded JSON or None}; restarts the driver past a case that crashes or hangs."""
    got, k = {}, 0
    while k < n:
        try:
            # RUN_TIMEOUT for the first case and 2 s for each later one: a slow, correct batch is
            # not cut short at a fixed limit; the case running at the limit is the one blamed.
            r = subprocess.run([exe, str(k), str(n)], capture_output=True, text=True, timeout=RUN_TIMEOUT + 2 * (n - k),
                               stdin=subprocess.DEVNULL)
            out, done = r.stdout, r.returncode == 0
        except subprocess.TimeoutExpired as e:
            out, done = (e.stdout or b"").decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or ""), False
        last = k - 1
        for line in out.splitlines():
            m = re.match(r"CASE (\d+) (.*)$", line)
            if m:
                i = int(m.group(1))
                try:
                    got[i] = json.loads(m.group(2))
                except ValueError:
                    got[i] = None
                last = max(last, i)
        if done and last >= n - 1:
            break
        if not done:
            got.setdefault(last + 1, None)  # the case that crashed or hung
            k = last + 2
        else:
            k = last + 1
    return got


# ---------------------------------------------------------------- the slice

class Slice:
    def __init__(self, name):
        d = os.path.join(SW, "slices", name)
        self.name = name
        self.sl = json.load(open(os.path.join(d, "slice.json")))
        cj = json.load(open(os.path.join(d, "chunks.json")))
        self.header, self.chunks = cj["header"], cj["chunks"]
        self.fns = {c["id"]: c for c in self.chunks if c["kind"] == "function"}
        self.blobs = json.load(open(os.path.join(d, "cases", "_blobs.json"), encoding="utf-8"))
        self.cases = {k: [json.loads(l) for l in open(os.path.join(d, "cases", k + ".jsonl"), encoding="utf-8")]
                      for k in self.fns}
        self.enums, self.structs = set(), {}
        for t in self.chunks:
            if t["kind"] != "type" or t["id"].startswith("const:"):
                continue
            if "Equatable" in t["code"].split(":")[0]:
                self.enums.add(t["mojo_name"])
            else:
                self.structs[t["mojo_name"]] = re.findall(r"^    var (\w+): (.+)$", t["code"], re.M)
        self.state = self.sl.get("state_fields", {})  # recorded key -> [Mojo path, Mojo type]
        # Large JSON arguments (IdfParser's schema) are recorded once; each is a function in
        # sw_blobs.mojo, which the module and the driver import, instead of a literal per case.
        self.json_blobs = sorted(k for k in self.blobs if k.startswith("j"))
        self.imports = ["from swarm_rt import *"] + (["from sw_blobs import *"] if self.json_blobs else [])

    def blob_files(self):
        if not self.json_blobs:
            return {}
        L = ["from swarm_rt import *", "from emberjson import Value", ""]
        for k in self.json_blobs:
            L += [f"def sw_blob_{k}() raises -> Value:",
                  f"{C.INDENT}return sw_json({mstr(json.dumps(self.resolve(self.blobs[k]), ensure_ascii=False))})", ""]
        return {"sw_blobs.mojo": "\n".join(L)}

    def reference(self):
        d = os.path.join(SW, "slices", self.name, "ref")
        return load_dir(d) if os.path.isdir(d) else {}

    def resolve(self, v):
        if isinstance(v, dict):
            if len(v) == 1 and "$str" in v:
                return self.blobs[v["$str"]]
            if len(v) == 1 and "$json" in v:
                return self.resolve(self.blobs[v["$json"]])
            return {k: self.resolve(x) for k, x in v.items()}
        if isinstance(v, list):
            return [self.resolve(x) for x in v]
        return v


# ---------------------------------------------------------------- Mojo literals

def mstr(s):
    out = []
    for ch in s:
        o = ord(ch)
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif o < 0x20 or o == 0x7F:
            out.append(f"\\x{o:02x}")
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def split_args(s):
    depth, cur, out = 0, "", []
    for ch in s:
        if ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
            continue
        depth += ch in "[("
        depth -= ch in "])"
        cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def lit(S, t, v):
    """The Mojo expression of type `t` for the recorded value `v`."""
    raw, v = v, S.resolve(v)
    if t == "Float64":
        if isinstance(v, dict):
            return {"NaN": "nan[DType.float64]()", "Infinity": "inf[DType.float64]()",
                    "-Infinity": "-inf[DType.float64]()", "-0": "-Float64(0.0)"}[v["$num"]]
        return f"Float64({float(v)!r})"
    if t == "Int":
        return str(int(v))
    if t == "Bool":
        return "True" if v else "False"
    if t == "UInt8":
        return f"UInt8({ord(v) if v else 0})"
    if t == "String":
        return f"String({mstr(v)})"
    if t == "Value":
        if isinstance(raw, dict) and len(raw) == 1 and "$json" in raw:
            return f"sw_blob_{raw['$json']}()"
        return f"sw_json({mstr(json.dumps(v, ensure_ascii=False))})"
    if t in S.enums:
        return f"{t}({int(v)})"
    decoders = {"List[Tuple[String, Bool]]": "sw_dec_lts", "List[String]": "sw_dec_ls", "List[Float64]": "sw_dec_lf",
                "Dict[String, String]": "sw_dec_dss"}
    if t in decoders:
        return f"{decoders[t]}(sw_json({mstr(json.dumps(v, ensure_ascii=False))}))"
    m = re.fullmatch(r"Tuple\[(.*)\]", t)
    if m:
        return "(" + ", ".join(lit(S, it, x) for it, x in zip(split_args(m.group(1)), v)) + ")"
    raise ValueError(f"no literal for Mojo type {t}")


def default(S, t):
    return {"Float64": "Float64(0.0)", "Int": "0", "Bool": "False", "UInt8": "UInt8(0)", "String": 'String("")',
            "Value": "sw_null()"}.get(t, f"{t}(0)" if t in S.enums else f"{t}()")


def same_expr(S, t, x, v):
    """A Mojo condition: the value `x` of type `t` agrees with the recorded `v`."""
    if t == "Float64":
        return f"sw_feq({x}, {lit(S, t, v)})"
    if t in ("Int", "Bool", "UInt8", "String") or t in S.enums:
        return f"{x} == {lit(S, t, v)}"
    if t == "Value":
        return f"sw_same({x}, {lit(S, t, v)})"
    return f"sw_same(sw_enc({x}), sw_enc({lit(S, t, v)}))"


def enc_expr(S, t, x):
    if t in S.enums:
        return f"sw_enc({x}.value)"
    if t in S.structs:
        return f"sw_obj_{t}({x})"
    return f"sw_enc({x})"


# ---------------------------------------------------------------- replay stubs

def replay_stub(S, fn, entries):
    """The Mojo body of `fn` that answers the recorded calls `entries` (and raises for others)."""
    lines = [fn["signature"]]
    I = C.INDENT
    seen = set()
    for e in entries:
        key = json.dumps([e["args"], e["self"], e["state"], e["evals"][:2]], sort_keys=True)
        if key in seen:
            continue
        seen.add(key)
        conds, last = [], []
        for p, a in zip(fn["params"], e["args"]):
            if p["kind"] == "state":
                conds += [same_expr(S, typ, f"{p['name']}.{path}", e["state"][k])
                          for k, (path, typ) in S.state.items() if e["state"] and k in e["state"]]
            elif p["kind"] == "function":
                # Evaluated only once everything else matched: at another call's point it would
                # reach replays that have no answer there.
                for x, y in e["evals"][:2]:
                    last.append(f"sw_feq({p['name']}({lit(S, 'Float64', x)}), {lit(S, 'Float64', y)})")
            elif a is not None:
                conds.append(same_expr(S, p["type"], p["name"], a))
        if fn["self"] in ("mut", "read") and e["self"]:
            ftypes = dict(S.structs[fn["owner"]])
            conds += [same_expr(S, ftypes[f], f"self.{C.ident(f)}", v) for f, v in e["self"].items() if f in ftypes]
        conds += last
        lines.append(f"{I}if {' and '.join(conds) or 'True'}:")
        body = []
        for p, a in zip(fn["params"], e["args_after"] or []):
            if a is not None and p["conv"] == "mut" and p["kind"] == "value":
                body.append(f"{p['name']} = {lit(S, p['type'], a)}")
        if fn["self"] == "mut" and e["self_after"]:
            ftypes = dict(S.structs[fn["owner"]])
            body += [f"self.{C.ident(f)} = {lit(S, ftypes[f], v)}" for f, v in e["self_after"].items() if f in ftypes]
        if e["state_after"] and any(p["kind"] == "state" and p["conv"] == "mut" for p in fn["params"]):
            sp = next(p["name"] for p in fn["params"] if p["kind"] == "state")
            body += [f"{sp}.{path} = {lit(S, typ, e['state_after'][k])}" for k, (path, typ) in S.state.items()
                     if k in e["state_after"]]
        if e["raised"] is not None:
            body.append(f"raise Error({mstr('replayed: ' + e['raised'])})")
        elif fn["ret"]:
            body.append(f"return {lit(S, fn['ret'], e['out'])}")
        else:
            body.append("return")
        lines += [I * 2 + b for b in body]
    lines.append(f"{I}raise Error({mstr('replay: no recorded call of ' + fn['id'] + ' matches')})")
    return "\n".join(lines) + "\n"


def calls_to(S, callee, cases):
    return [c for case in cases for c in case["calls"] if c["fn"] == callee]


# ---------------------------------------------------------------- drivers

def case_fn(S, fn, case, idx):
    I = C.INDENT
    L = [f"def sw_case_{idx}() raises -> String:", f"{I}var o = Object()"]
    if any(p["kind"] == "state" for p in fn["params"]):
        L.append(f"{I}var state = EnergyPlusData()")
        for k, (path, typ) in S.state.items():
            if case["state"] and k in case["state"]:
                L.append(f"{I}state.{path} = {lit(S, typ, case['state'][k])}")
    if fn["self"] in ("mut", "read"):
        ftypes = dict(S.structs[fn["owner"]])
        L.append(f"{I}var obj = {fn['owner']}()")
        for f, v in (case["self"] or {}).items():
            if f in ftypes:
                L.append(f"{I}obj.{C.ident(f)} = {lit(S, ftypes[f], v)}")
    names = []
    for i, (p, a) in enumerate(zip(fn["params"], case["args"])):
        if p["kind"] == "state":
            names.append("state")
        elif p["kind"] == "function":
            nm = f"fa{i}"
            L.append(f"{I}def {nm}(x: Float64) raises {{}} -> Float64:")
            for x, y in case["evals"]:
                L.append(f"{I * 2}if sw_feq(x, {lit(S, 'Float64', x)}):")
                L.append(f"{I * 3}return {lit(S, 'Float64', y)}")
            L.append(f"{I * 2}raise Error(\"an evaluation of the function argument the C++ never made\")")
            names.append(nm)
        else:
            nm = f"a{i}"
            L.append(f"{I}var {nm} = {lit(S, p['type'], a) if a is not None else default(S, p['type'])}")
            names.append(nm)
    target = {"mut": "obj.", "read": "obj.", "static": f"{fn['owner']}."}.get(fn["self"], "")
    call = f"{target}{C.ident(fn['name'])}({', '.join(names)})"
    L.append(f"{I}try:")
    if fn["ret"]:
        L += [f"{I * 2}var r = {call}", f"{I * 2}o[\"out\"] = {enc_expr(S, fn['ret'], 'r')}"]
    else:
        L += [f"{I * 2}{call}", f"{I * 2}o[\"out\"] = sw_null()"]
    L += [f"{I * 2}o[\"raised\"] = sw_null()", f"{I}except e:", f"{I * 2}o[\"out\"] = sw_null()",
          f"{I * 2}o[\"raised\"] = Value(String(e))", f"{I}var aa = Array()"]
    for p, nm in zip(fn["params"], names):
        L.append(f"{I}aa.append({enc_expr(S, p['type'], nm) if p['conv'] == 'mut' and p['kind'] == 'value' else 'sw_null()'})")
    L.append(f"{I}o[\"args_after\"] = Value(aa^)")
    if fn["self"] in ("mut", "read"):
        L.append(f"{I}o[\"self_after\"] = sw_obj_{fn['owner']}(obj)")
    if any(p["kind"] == "state" for p in fn["params"]):
        L.append(f"{I}o[\"state_after\"] = sw_state(state)")
    L.append(f"{I}return sw_write(Value(o^))")
    return "\n".join(L) + "\n"


def driver(S, plan):
    """plan: [(fn id, case)] in case order. Returns the driver's Mojo text."""
    I = C.INDENT
    out = ["from module import *"] + S.imports + ["from emberjson import Array, Object, Value",
           "from std.sys import argv", "from std.utils.numerics import inf, nan", ""]
    for name, fields in S.structs.items():
        out.append(f"def sw_obj_{name}(x: {name}) raises -> Value:")
        out.append(f"{I}var o = Object()")
        for f, t in fields:
            out.append(f"{I}o[{mstr(f)}] = {enc_expr(S, t, 'x.' + f)}")
        out += [f"{I}return Value(o^)", ""]
    if S.state:
        out.append("def sw_state(s: EnergyPlusData) raises -> Value:")
        out.append(f"{I}var o = Object()")
        for k, (path, typ) in S.state.items():
            out.append(f"{I}o[{mstr(k)}] = {enc_expr(S, typ, 's.' + path)}")
        out += [f"{I}return Value(o^)", ""]
    spans = {}
    for i, (fid, case) in enumerate(plan):
        start = len("\n".join(out).split("\n")) + 1
        text = case_fn(S, S.fns[fid], case, i)
        out.append(text)
        spans[i] = (start, start + text.count("\n"), fid)
    out += ["def main() raises:", f"{I}var args = argv()", f"{I}var start = Int(String(args[1]))",
            f"{I}var stop = Int(String(args[2]))", f"{I}for k in range(start, stop):"]
    for i in range(len(plan)):
        out.append(f"{I * 2}{'if' if i == 0 else 'elif'} k == {i}:")
        out.append(f"{I * 3}try:")
        out.append(f"{I * 4}print(\"CASE {i}\", sw_case_{i}(), flush=True)")
        out.append(f"{I * 3}except e:")
        out.append(f"{I * 4}print(\"CASE {i}\", '{{\"driver_error\": true}}', flush=True)")
    if not plan:
        out.append(f"{I * 2}pass")
    return "\n".join(out) + "\n", spans


# ---------------------------------------------------------------- comparing

def norm(v):
    if isinstance(v, dict) and len(v) == 1 and "$num" in v:
        return {"NaN": math.nan, "Infinity": math.inf, "-Infinity": -math.inf, "-0": -0.0}[v["$num"]]
    return v


def eqv(a, b, strict=False):
    a, b = norm(a), norm(b)
    num = lambda x: isinstance(x, (int, float)) and not isinstance(x, bool)
    if num(a) or num(b):
        if not (num(a) and num(b)) or (strict and isinstance(a, float) != isinstance(b, float)):
            return False
        a, b = float(a), float(b)
        if math.isnan(a) or math.isnan(b):
            return math.isnan(a) and math.isnan(b)
        return a == b and math.copysign(1, a) == math.copysign(1, b)
    if isinstance(a, list) or isinstance(b, list):
        return isinstance(a, list) and isinstance(b, list) and len(a) == len(b) and all(eqv(x, y, strict) for x, y in zip(a, b))
    if isinstance(a, dict) or isinstance(b, dict):
        return isinstance(a, dict) and isinstance(b, dict) and a.keys() == b.keys() and all(eqv(a[k], b[k], strict) for k in a)
    return a == b


# Raises that are the judge's own, never the port's answer to a raising case: a contract stub, a
# replay stub asked a call it has no record of, a Mojo panic (pitfalls: an unported stub matched
# every thrown case).
NOT_AN_ANSWER = ("not ported: ", "replay: no recorded call", "panic in ")


def agree(S, fn, case, got):
    """None when the port's run agrees with the recorded case, else what differs. Numbers inside
    JSON values compare by kind too (nlohmann keeps 1 and 1.0 apart); typed Float64 and Int do not."""
    if got is None or got.get("driver_error"):
        return "crashed, hung or could not run"
    if got["raised"] is not None and str(got["raised"]).startswith(NOT_AN_ANSWER):
        return f"raised: {got['raised']}"
    if case["raised"] is not None:
        return None if got["raised"] is not None else f"the C++ raised ({case['raised']}), the port did not"
    if got["raised"] is not None:
        return f"raised: {got['raised']}"
    if fn["ret"] and not eqv(S.resolve(case["out"]), got["out"], fn["ret"] == "Value"):
        return f"result {json.dumps(S.resolve(case['out']))[:200]}, port {json.dumps(got['out'])[:200]}"
    for i, (p, a) in enumerate(zip(fn["params"], case["args_after"] or [])):
        if a is not None and p["kind"] == "value" and not eqv(S.resolve(a), got["args_after"][i], p.get("type") == "Value"):
            return f"argument {p['name']} after the call {json.dumps(S.resolve(a))[:200]}, port {json.dumps(got['args_after'][i])[:200]}"
    for k, want in (case["self_after"] or {}).items():
        have = (got.get("self_after") or {}).get(k)
        fields = dict(S.structs.get(fn["owner"], []))
        if k in fields and not eqv(S.resolve(want), have, fields[k] == "Value"):
            return f"field {k} after the call {json.dumps(S.resolve(want))[:200]}, port {json.dumps(have)[:200]}"
    for k, want in (case["state_after"] or {}).items():
        if k in S.state and not eqv(S.resolve(want), (got.get("state_after") or {}).get(k)):
            return f"state {k} after the call {want}, port {(got.get('state_after') or {}).get(k)}"
    return None


# ---------------------------------------------------------------- judging

def score(S, plan, got):
    res, fails = {}, {}
    for i, (fid, case) in enumerate(plan):
        r = res.setdefault(fid, [0, 0])
        r[1] += 1
        why = agree(S, S.fns[fid], case, got.get(i))
        if why is None:
            r[0] += 1
        elif len(fails.setdefault(fid, [])) < 3:
            fails[fid].append({"args": S.resolve(case["args"]), "why": why})
    return res, fails


def errors_in(stderr, fname):
    return [int(m.group(1)) for m in re.finditer(re.escape(fname) + r":(\d+):\d+: error", stderr)]


def first_errors(stderr, n=6):
    return "\n".join([l for l in stderr.splitlines() if "error:" in l][:n]) or stderr[-800:]


def isolated(S, fid, chunk_files):
    fn = S.fns[fid]
    cases = S.cases[fid]
    bodies = {fid: chunk_files[fid]} if fid in chunk_files else {}
    for c in fn["callees"]:
        if c != fid:
            bodies[c] = replay_stub(S, S.fns[c], calls_to(S, c, cases))
    module, _ = C.assemble(S.chunks, bodies, S.header + S.imports)
    plan = [(fid, c) for c in cases]
    drv, _ = driver(S, plan)
    exe, err, work = mojo_build({"module.mojo": module, "driver.mojo": drv, **S.blob_files()})
    try:
        if not exe:
            return [0, len(cases)], first_errors(err), {}
        res, fails = score(S, plan, run_cases(exe, len(plan)))
        return res.get(fid, [0, len(cases)]), None, fails
    finally:
        shutil.rmtree(work, ignore_errors=True)


def glued(S, chunk_files, pre_swap=()):
    """`pre_swap`: chunks known not to build (their isolated build failed), swapped up front.
    Otherwise a failed build blames the chunk of its first error only: a syntax error makes the
    parser report lines far past it."""
    plan = [(fid, c) for fid in S.fns for c in S.cases[fid]]
    drv, dspans = driver(S, plan)
    bodies = dict(chunk_files)
    swapped, errors = [], {}
    all_calls = {}
    for fid in S.fns:
        for case in S.cases[fid]:
            for c in case["calls"]:
                all_calls.setdefault(c["fn"], []).append(c)

    refs = S.reference()

    def swap(b, why):
        # The stand-in must answer every call the other chunks make, which recorded cases cover
        # only in part: the hand-written reference port where there is one, else a replay stub.
        # Either way the swapped function scores 0.
        swapped.append(b)
        errors[b] = why
        bodies[b] = refs.get(b) or replay_stub(S, S.fns[b], all_calls.get(b, []) + [dict(c, fn=b) for c in S.cases[b]])

    for b in pre_swap:
        swap(b, "does not build alone (see its isolated build error)")
    # A function with no chunk at all gets the same stand-in as one that does not build, so a
    # model gains nothing by sending a broken chunk instead of none; it scores 0 too.
    missing = [f for f in S.fns if f not in chunk_files]
    for b in missing:
        bodies[b] = refs.get(b) or replay_stub(S, S.fns[b], all_calls.get(b, []) + [dict(c, fn=b) for c in S.cases[b]])
    while True:
        module, spans = C.assemble(S.chunks, bodies, S.header + S.imports)
        exe, err, work = mojo_build({"module.mojo": module, "driver.mojo": drv, **S.blob_files()})
        if exe:
            break
        shutil.rmtree(work, ignore_errors=True)
        blame = []
        for m in re.finditer(r"(module|driver)\.mojo:(\d+):\d+: error", err):
            line = int(m.group(2))
            if m.group(1) == "module":
                blame += [k for k, (a, b) in spans.items() if a <= line <= b]
            else:
                blame += [fid for (a, b, fid) in dspans.values() if a <= line <= b]
        blame = [b for b in dict.fromkeys(blame) if b not in swapped]
        if not blame:
            return None, swapped, dict(errors, _module=first_errors(err))
        swap(blame[0], first_errors(err))
    try:
        res, fails = score(S, plan, run_cases(exe, len(plan)))
    finally:
        shutil.rmtree(work, ignore_errors=True)
    for b in swapped + missing:
        res[b] = [0, len(S.cases[b])]
    return (res, fails), swapped, errors


def judge(name, chunk_files, isolated_too=True):
    S = Slice(name)
    out = {"isolated": {}, "glued": {}, "swapped": [], "build_errors": {}, "entry": [0, 0], "fails": {}}
    jobs = {}
    with cf.ThreadPoolExecutor(BUILD_WORKERS) as ex:
        if isolated_too:
            jobs = {fid: ex.submit(isolated, S, fid, chunk_files) for fid in S.fns}
        for fid, j in jobs.items():
            res, err, fails = j.result()
            out["isolated"][fid] = res
            out.setdefault("isolated_fails", {})[fid] = fails.get(fid, [])
            if err:
                out["build_errors"][fid] = err
    pre = [f for f in out["build_errors"] if f in chunk_files]
    gres, swapped, errors = glued(S, chunk_files, pre)
    out["swapped"] = swapped
    out["build_errors"].update({f"glued:{k}": v for k, v in errors.items()})
    if gres is None:
        out["glued"] = {fid: [0, len(S.cases[fid])] for fid in S.fns}
    else:
        res, fails = gres
        out["glued"] = {fid: res.get(fid, [0, len(S.cases[fid])]) for fid in S.fns}
        out["fails"] = fails
    for e in S.sl["entry"]:
        out["entry"][0] += out["glued"][e][0]
        out["entry"][1] += out["glued"][e][1]
    # End to end only counts when no stand-in sat inside the glued module.
    out["missing"] = [f for f in S.fns if f not in chunk_files]
    out["entry_clean"] = out["entry"] if not (out["swapped"] or out["missing"]) else [0, out["entry"][1]]
    return out


def load_dir(d):
    """Chunk files from a folder: <id with :: as __>.mojo (ref/ and the swarm's output use this)."""
    out = {}
    for f in sorted(os.listdir(d)):
        if f.endswith(".mojo"):
            out[f[:-5].replace("__", "::")] = open(os.path.join(d, f), encoding="utf-8").read()
    return out


def chunk_file(fid):
    return fid.replace("::", "__") + ".mojo"


if __name__ == "__main__":
    name = sys.argv[1]
    files = load_dir(sys.argv[2]) if len(sys.argv) > 2 else {}
    r = judge(name, files)
    json.dump(r, sys.stdout, indent=1)
    print()
