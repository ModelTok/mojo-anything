"""--ctx graph: context_trim plus the function's neighbours in the code, found by identity rather than by text likeness.

GraphRAG over the skeleton: a call in the C++ is resolved to the function it most likely names (same struct, then same
namespace, then same file, by the qualified C++ name), and the prompt gets
  - those callees' declarations only (not every overload that shares the short name), and
  - Mojo bodies already accepted in .build/bodies.json for those callees, else for functions of the same struct or file:
    replay-verified first, then compiled; a body that is only `pass` is never shown.
The function's own stored body, and any body of a function with the same C++ text, are never shown.
"""
import collections, glob, json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, ".build")
MAX_EXAMPLES, MAX_LINES = 3, 40
_state = {}


def _load(idx, cpp_text):
    if _state:
        return _state
    by_usr = {f["usr"]: k for k, f in idx["functions"].items()}
    store = json.load(open(os.path.join(B, "bodies.json"))) if os.path.exists(os.path.join(B, "bodies.json")) else {}
    rep = {}
    for f in [os.path.join(B, "replay", "result.json")] + glob.glob(os.path.join(B, "replay-store", "*", "result.json")):
        if os.path.exists(f):
            rep.update({k: v for k, v in json.load(open(f))["functions"].items() if v.get("status") != "skip"})
    bodies, verified = {}, set()
    for old, v in store.items():
        k = by_usr.get(v["usr"])
        if not k or idx["functions"][k]["decl"] != v["decl"]:
            continue
        code = [x for x in (l.split("#")[0].strip() for l in v["body"]) if x and not re.fullmatch(r'""".*"""', x)]
        if code in ([], ["pass"]) or len(v["body"]) > MAX_LINES:
            continue
        bodies[k] = v["body"]
        if rep.get(old, {}).get("status") == "pass":
            verified.add(k)
    by_owner, by_file = collections.defaultdict(list), collections.defaultdict(list)
    for k, f in idx["functions"].items():
        by_owner[f["owner"]].append(k)
        by_file[f["file"]].append(k)
    norm = lambda c: re.sub(r"\s+", " ", re.sub(r"//[^\n]*|/\*.*?\*/", "", c or "", flags=re.S)).strip()
    key_of = {f["mojo"]: k for k, f in idx["functions"].items()}
    _state.update(bodies=bodies, verified=verified, by_owner=by_owner, by_file=by_file, key_of=key_of, norm=norm,
                  cpp_text=cpp_text)
    return _state


def _rank(fn, other):
    ns = lambda f: f["cpp"].rsplit("::", 1)[0]
    if fn["owner"] and other["owner"] == fn["owner"]:
        return 0
    if ns(other) == ns(fn) or ns(fn).startswith(ns(other) + "::"):
        return 1
    if other["file"] == fn["file"]:
        return 2
    return 3


def callees(fn, cpp, by_short):
    """{short name: [the closest-ranked functions of that name]}: one identity per call where the ranks decide it."""
    calls = set(re.findall(r"\b(\w+)\s*\(", cpp)) - {"if", "for", "while", "switch", "return", "sizeof"}
    out = {}
    for c in sorted(calls):
        cands = [o for o in by_short.get(c, []) if o["mojo"] != fn["mojo"]]
        cands = [o for o in cands if _rank(fn, o) < 3 or not o["owner"]]  # a method of an unrelated struct is another thing
        if cands:
            best = min(_rank(fn, o) for o in cands)
            out[c] = [o for o in cands if _rank(fn, o) == best][:2]
    return out


def make(context_trim, cpp_text):
    def context_graph(fn, cpp, idx, by_short):
        st = _load(idx, cpp_text)
        trim = context_trim(fn, cpp, idx, by_short)
        head = trim.split("\n\nFunctions it may call:\n", 1)[0]
        res = callees(fn, cpp, by_short)
        sigs = [(f"# method of {o['owner']}\n" if o["owner"] else "") + f"# C++ {o['cpp']}\n" + o["decl"]
                for os_ in res.values() for o in os_]
        parts = [head]
        if sigs:
            parts.append("Functions it calls (resolved to the closest definition):\n" + "\n".join(sigs[:30]))
        me = st["key_of"].get(fn["mojo"])
        mine = st["norm"](cpp)
        def ok(k):
            return k != me and k in st["bodies"] and st["norm"](st["cpp_text"](idx["functions"][k])) != mine
        callee_keys = [st["key_of"][o["mojo"]] for os_ in res.values() for o in os_ if o["mojo"] in st["key_of"]]
        near = [k for k in st["by_owner"].get(fn["owner"], []) if fn["owner"]] + st["by_file"].get(fn["file"], [])
        picked, seen = [], set()
        for group in (callee_keys, near):
            for k in sorted((k for k in group if ok(k)), key=lambda k: (k not in st["verified"], len(st["bodies"][k]))):
                if k not in seen and len(picked) < MAX_EXAMPLES:
                    seen.add(k)
                    picked.append(k)
        if picked:
            ex = []
            for k in picked:
                f = idx["functions"][k]
                tag = "replay-verified" if k in st["verified"] else "compiles"
                why = "called here" if k in callee_keys else ("same struct" if fn["owner"] and f["owner"] == fn["owner"] else "same file")
                ex.append(f"# {f['cpp']} ({why}; {tag})\n{f['decl']}\n" + "\n".join(st["bodies"][k]))
            parts.append("Already-ported Mojo of neighbouring functions (follow their conventions):\n" + "\n\n".join(ex))
        return "\n\n".join(parts)
    return context_graph
