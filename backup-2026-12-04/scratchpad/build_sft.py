"""Training rows with the prompts fill.py sends, from stored bodies and saved repair rounds. No API, no model.

    python3 evolve/whole/build_sft.py [--out .build/sft] [--exclude .build/fill/pick150.txt]

Every prompt is rebuilt with fill.py's current rules and context, and the answer is the one `def` fill.py
asks for. Rows (Alpaca keys plus `meta`):
  translate  C++ to a stored body
  repair     a failed earlier reply and its compiler errors to the reply that was stored
meta.tier says how far the target was checked:
  verified   every usable recorded case replays bit for bit (.build/replay, body unchanged since; or .build/replay-store)
  compiled   the package compiles with it; nobody has compared its results
Left out: the --exclude functions and any function with the same C++ as one of them, held-out files (whole
files, HELDOUT_SHARE of them), bodies that fail or crash in replay (not those that only reach a stub), lint failures, template bodies, and all but
EMPTY_KEPT of the bodies whose C++ is empty. heldout_ids.json lists the held-out functions.
"""
import collections, glob, hashlib, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill, replay  # noqa: E402

B, HELDOUT_SHARE, EMPTY_KEPT = fill.B, 0.10, 40
# runs whose prompts carry the real names (the anonymised ones do not fit the current prompt)
RUNS = ["wave1", "wave2", "pilot60", "pilot60b", "base3-deepseek", "ab-full", "ab-trim", "ab2-plain", "ab3-plain", "ab3-idioms", "ab4-full"]


def opt(k, d):
    return sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d


def norm(cpp):
    """The C++ body without comments and blanks, to find the same function under another name."""
    return re.sub(r"\s+", "", fill.cpp_body(cpp) or "")


def strip(body):
    return [l.rstrip() for l in body if l.strip()]


def answer(fn, body):
    b = list(body)
    while b and not b[-1].strip():
        b.pop()
    return fn["decl"].rstrip() + "\n" + "\n".join(b)


def split_errors(prompt):
    """(previous body text, errors) of a saved repair prompt, or None."""
    m = re.search(r"Your previous Mojo:\n(.*?)\n\nMojo compiler errors in it:\n(.*?)\n\nFix them; reply with the whole def again\.", prompt, re.S)
    return m.groups() if m else None


def main():
    fill.CTX, fill.ANON = fill.context_trim, False  # fill.py's defaults
    out = os.path.join(B, "sft") if "--out" not in sys.argv else os.path.abspath(opt("--out", ""))
    os.makedirs(out, exist_ok=True)
    idx = json.load(open(os.path.join(B, "skeleton_index.json")))
    store = json.load(open(os.path.join(B, "bodies.json")))
    F = idx["functions"]
    by_short = {}
    for f in F.values():
        by_short.setdefault(f["cpp"].split("::")[-1], []).append(f)
    exclude = set(re.split(r"[,\s]+", open(opt("--exclude", os.path.join(B, "fill", "pick150.txt"))).read().strip()))
    cpp = {k: fill.cpp_text(F[k]) for k in store}
    held_cpp = {norm(fill.cpp_text(F[k])) for k in exclude} - {""}
    rep = json.load(open(os.path.join(B, "replay", "result.json")))["functions"]
    fresh = {}  # replays of the store as it is now (replay.py --out .build/replay-store/c*)
    for f in glob.glob(os.path.join(B, "replay-store", "*", "result.json")):
        fresh.update({k: v for k, v in json.load(open(f))["functions"].items() if v["status"] != "skip"})
    rep.update(fresh)
    replayed = open(os.path.join(B, "replay", "pkg", "ep", "__init__.mojo")).read().splitlines()
    replayed = {l.strip() for l in replayed}

    # held-out files: whole files in hash order until their share of the functions with a usable body is reached
    usable = [k for k in store if k not in exclude and fill.cpp_body(cpp[k]) and not fill.template(F[k], cpp[k])]
    count = collections.Counter(F[k]["file"] for k in usable)
    held, n = set(), 0
    for f in sorted(count, key=lambda f: hashlib.sha1(("sft" + f).encode()).hexdigest()):
        if n >= HELDOUT_SHARE * len(usable):
            break
        held.add(f)
        n += count[f]

    why, rows, tier_of, seen = collections.Counter(), [], {}, set()
    empties = []
    for k in sorted(store, key=lambda k: int(k[1:])):
        fn, c, body = F[k], cpp[k], store[k]["body"]
        st = rep.get(k, {}).get("status")
        if st == "fail" and all("not ported: " in x for x in rep[k]["first"]):
            st = "unported callee"  # its own lines were not shown wrong: the case stops in a stub it calls
        if k in exclude:
            why["excluded id"] += 1
        elif fn["file"] in held:
            why["held-out file"] += 1
        elif norm(c) and norm(c) in held_cpp:
            why["same C++ as an excluded function"] += 1
        elif st in ("fail", "crash"):
            why["wrong in replay"] += 1
        elif not fill.cpp_body(c):
            empties.append(k)
        elif fill.template(fn, c):
            why["template"] += 1
        elif fill.lint(body, c):
            why["lint"] += 1
        elif fill.extract(answer(fn, body), fn) is None or strip(fill.extract(answer(fn, body), fn)) != strip(body):
            why["answer does not read back as the body"] += 1
        elif (norm(c), tuple(strip(body)), fn["owner"]) in seen:
            why["duplicate"] += 1
        else:
            seen.add((norm(c), tuple(strip(body)), fn["owner"]))
            same = all(l.strip() in replayed for l in strip(body))
            tier_of[k] = "verified" if st == "pass" and (same or k in fresh) else "compiled"
    for k in sorted(empties, key=lambda k: hashlib.sha1(k.encode()).hexdigest())[:EMPTY_KEPT]:
        if [x for x in (l.split("#")[0].strip() for l in store[k]["body"]) if x] in (["pass"], []):
            tier_of[k] = "compiled"
    why["empty C++, not kept"] = len(empties) - sum(k in tier_of for k in empties)

    def row(kind, k, p, body):
        fn = F[k]
        return {"system": fill.RULES, "instruction": p, "input": "", "output": answer(fn, body),
                "meta": {"id": k, "kind": kind, "tier": tier_of[k], "file": fn["file"], "cpp": fn["cpp"]}}

    for k in sorted(tier_of, key=lambda k: int(k[1:])):
        rows.append(row("translate", k, fill.prompt(k, F[k], cpp[k], idx, by_short)[0], store[k]["body"] or ["    pass"]))
    got, pairs = set(), collections.Counter()
    for run in RUNS:
        d = os.path.join(B, "fill", run)
        for rnd in (1, 2):
            for k in tier_of:
                pp, rp = (os.path.join(d, f"{w}-r{rnd}-{k}.txt") for w in ("prompt", "reply"))
                if not (os.path.exists(pp) and os.path.exists(rp)):
                    continue
                prev = split_errors(open(pp).read())
                new = fill.extract(open(rp).read(), F[k])
                if not prev or new is None:
                    pairs["no errors or no def"] += 1
                elif strip(new) != strip(store[k]["body"]):
                    pairs["not the stored body"] += 1
                elif (k, prev) in got:
                    pairs["duplicate"] += 1
                else:
                    got.add((k, prev))
                    pairs["kept"] += 1
                    rows.append(row("repair", k, fill.prompt(k, F[k], cpp[k], idx, by_short, prev[1], prev[0])[0], new))

    # the rules fill.py itself relies on must hold for what is written
    for r in rows:
        k = r["meta"]["id"]
        assert k not in exclude and r["meta"]["file"] not in held
        assert r["output"].startswith(F[k]["decl"].rstrip()) and "```" not in r["output"]
    for name, keep in (("all", lambda r: True), ("verified", lambda r: r["meta"]["tier"] == "verified")):
        with open(os.path.join(out, f"ep_fill_{name}.jsonl"), "w") as fh:
            for r in rows:
                if keep(r):
                    fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    held_ids = sorted((k for k, f in F.items() if f["file"] in held and k not in exclude and fill.cpp_body(fill.cpp_text(f))), key=lambda k: int(k[1:]))
    with_cases = [k for k in held_ids if replay.usable(k, 8)]
    json.dump({"files": sorted(held), "ids": held_ids, "with_recorded_cases": with_cases},
              open(os.path.join(out, "heldout_ids.json"), "w"), indent=1)
    tab = collections.Counter((r["meta"]["kind"], r["meta"]["tier"]) for r in rows)
    print("rows", len(rows), dict(tab))
    print("left out", dict(why))
    print("repair rounds", dict(pairs))
    print(f"held out: {len(held)} files, {len(held_ids)} functions, {len(with_cases)} with usable recorded cases")
    print("functions with usable recorded cases, whole index, outside the excluded:",
          sum(1 for k, f in F.items() if k not in exclude and fill.cpp_body(fill.cpp_text(f)) and replay.usable(k, 8)))


if __name__ == "__main__":
    main()
