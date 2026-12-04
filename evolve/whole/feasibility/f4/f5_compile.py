"""F5, compile half: in every clone class (classes.json) with exactly one member in bodies.json, take
that member's Mojo body, map its role tokens back to each other member's names, splice all of them
into a copy of the skeleton package (with every stored body, as fill.py does) and check with
`mojo package`, dropping bodies whose lines carry errors until the package is clean.

Usage: python3 evolve/whole/feasibility/f4/f5_compile.py [--dry]
Writes f5_result.json and restored/<F>.mojo here. Writes nothing else.
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
WHOLE = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, WHOLE)
import fill  # noqa: E402

idx = json.load(open(os.path.join(fill.B, "skeleton_index.json")))
F = idx["functions"]
keys = json.load(open(os.path.join(HERE, "keys.json")))
classes = json.load(open(os.path.join(HERE, "classes.json")))
store = json.load(open(os.path.join(fill.B, "bodies.json")))
by_usr = {f["usr"]: k for k, f in F.items()}
store = {k: v for k, v in store.items() if k in F and F[k]["usr"] == v["usr"] and F[k]["decl"] == v["decl"]}
field_mojo = {}
for fl in idx["fields"].values():
    for c, m, *_ in fl:
        field_mojo.setdefault(c, set()).add(m)


def mojo_names(role, entry, decl=""):
    """Spellings an entity of the C++ side can have in a Mojo body, longest first."""
    name, usr, rl = entry
    last = name.split("::")[-1]
    out = []
    if rl == "param":
        # mojo_ident adds `_` after a keyword (min, max, ...): take the spelling the declaration uses
        out.append("p_" + name + "_" if re.search(r"\bp_" + re.escape(name) + r"_\b", decl) else "p_" + name)
    elif rl == "func" and usr in by_usr:
        m = F[by_usr[usr]]["mojo"]
        out += [m, m.split(".")[-1]]
    elif rl in ("type", "enum", "global", "func"):
        q = name[len("EnergyPlus::"):] if name.startswith("EnergyPlus::") else name
        out += [q.replace("::", "__"), "__".join(q.split("::")[-2:]), last]
    elif rl in ("field", "state"):
        out += sorted(field_mojo.get(last, {last}), key=len, reverse=True)
    out.append(last)
    seen = []
    for x in out:
        if x and x not in seen:
            seen.append(x)
    return seen


def restore(body, ka, kb, da="", db=""):
    """Rename body (written for ka's function) to kb's names; returns (text, notes)."""
    text = "\n".join(body)
    subs, notes = [], []
    for tok, ea in ka["roles"].items():
        eb = kb["roles"].get(tok)
        if eb is None:
            notes.append(f"{tok} missing")
            continue
        if ea[0] == eb[0] and ea[1] == eb[1]:
            continue
        na, nb = mojo_names(tok, ea, da), mojo_names(tok, eb, db)
        for i, a in enumerate(na):
            subs.append((a, nb[min(i, len(nb) - 1)]))
    # literals that differ, matched by position, replaced when the Mojo text holds exactly one of A's
    for la, lb in zip(ka["lits"], kb["lits"]):
        if la != lb:
            a = la.rstrip("fFlLuU")
            b = lb.rstrip("fFlLuU")
            pat = r"(?<![\w.])" + re.escape(a) + r"(?![\w.])"
            if len(re.findall(pat, text)) == 1:
                subs.append(("LIT:" + a, b))
            else:
                notes.append(f"literal {la}->{lb} not placed")
    # two phases through placeholders so a swap (a->b, b->a) does not chain
    ph = {}
    subs.sort(key=lambda s: -len(s[0]))
    done = set()
    for i, (a, b) in enumerate(subs):
        if a in done:
            continue
        done.add(a)
        key = f"\x00{i}\x00"
        if a.startswith("LIT:"):
            pat = r"(?<![\w.])" + re.escape(a[4:]) + r"(?![\w.])"
        else:
            pat = r"(?<![\w])" + re.escape(a) + r"(?!\w)"
        text, n = re.subn(pat, key, text)
        if n:
            ph[key] = b
    for k, b in ph.items():
        text = text.replace(k, b)
    return text.split("\n"), notes


def main():
    jobs = []
    for key, members in classes.items():
        have = sorted((m for m in members if m in store), key=lambda m: int(m[1:]))
        # default: the brief's case, exactly one stored member; --any: the lowest-numbered stored member
        # is the source for every other member, stored ones included (their own body is set aside)
        if len(have) != 1 and not ("--any" in sys.argv and have):
            continue
        a = have[0]
        for b in members:
            if b != a and b in F and "not ported" not in "":
                jobs.append((a, b))
    print(f"{len(jobs)} restorations from {len({a for a, _ in jobs})} stored bodies")
    fills, notes = {}, {}
    os.makedirs(os.path.join(HERE, "restored"), exist_ok=True)
    for a, b in jobs:
        body, n = restore(store[a]["body"], keys[a], keys[b], F[a]["decl"], F[b]["decl"])
        fills[b], notes[b] = body, n
        open(os.path.join(HERE, "restored", b + ".mojo"), "w").write(
            F[b]["decl"] + "\n" + "\n".join("    " + x for x in body) + f"\n# from {a}\n")
    if "--dry" in sys.argv:
        return
    base = open(os.path.join(fill.B, "skeleton", "pkg", "ep", "__init__.mojo")).read()
    prelude = open(os.path.join(fill.B, "skeleton", "pkg", "ep", "prelude.mojo")).read()
    base, _ = fill.splice(base, {k: v["body"] for k, v in store.items() if k not in fills}, idx)
    work = os.path.join(HERE, "work")
    rc, errs, log = fill.check(base, prelude, work)
    print(f"base (skeleton + {len(store)} stored bodies): rc {rc}, {len(errs)} errors")
    if rc != 0 or errs:
        open(os.path.join(HERE, "base.log"), "w").write(log)
        sys.exit("base does not compile; see base.log")
    active, bad, passes = dict(fills), {}, 0
    while active:
        passes += 1
        text, spans = fill.splice(base, active, idx)
        rc, errs, log = fill.check(text, prelude, work)
        print(f"pass {passes}: {len(active)} bodies, rc {rc}, {len(errs)} errors", flush=True)
        if rc == 0 and not errs:
            break
        hit = {}
        for ln, msg in errs:
            for k, (lo, hi) in spans.items():
                if lo <= ln <= hi:
                    hit.setdefault(k, []).append(f"line {ln - lo}: {msg}")
        if not hit:
            open(os.path.join(HERE, "unmapped.log"), "w").write(log)
            print("errors outside the restored bodies; stopping")
            for k in active:
                bad[k] = ["unmapped"]
            active = {}
            break
        for k, e in hit.items():
            bad[k] = e[:8]
            active.pop(k)
    src = {b: a for a, b in jobs}
    # a stored target: is the renamed body the same text as the one the model wrote for it?
    same = sorted(b for a, b in jobs if b in store and [x.rstrip() for x in fills[b]] == [x.rstrip() for x in store[b]["body"]])
    print(f"stored targets {sum(1 for _, b in jobs if b in store)}, renamed body identical to its stored body: {len(same)}")
    json.dump({"jobs": len(jobs), "compiled": sorted(active), "failed": bad, "notes": notes, "source": src, "identical_to_stored": same, "stored_targets": sorted(b for _, b in jobs if b in store),
               "passes": passes}, open(os.path.join(HERE, "f5_result_any.json" if "--any" in sys.argv else "f5_result.json"), "w"), indent=1)
    print(f"compiled {len(active)}/{len(jobs)} ({100 * len(active) / max(1, len(jobs)):.1f}%)")


if __name__ == "__main__":
    main()
