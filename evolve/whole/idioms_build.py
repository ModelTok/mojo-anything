"""Builds the idiom table for the fill prompt from F6's mining (feasibility/f6/.out/units):
the top N depth-2 statement idioms, each with a real C++ example and a Mojo translation of that
example made once by an OpenRouter model (one call for all N), plus, for every function (USR), the
idioms its statements use. Writes .build/idioms.json:
    {"idioms": {hash: {"rank", "count", "idiom", "cpp", "mojo"}}, "by_usr": {usr: [hash, ...]}}

    python3 evolve/whole/idioms_build.py [--top 50] [--model M]
"""
import collections, glob, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill  # noqa: E402
from fill import api_run  # noqa: E402

UNITS = os.path.join(HERE, "feasibility", "f6", ".out", "units")


def main():
    a = sys.argv
    opt = lambda k, d: a[a.index(k) + 1] if k in a else d
    top, model = int(opt("--top", "50")), opt("--model", "deepseek/deepseek-v4.1-flash")
    count, example, by_usr = collections.Counter(), {}, {}
    for p in glob.glob(os.path.join(UNITS, "*.json")):
        d = json.load(open(p))
        for h, (idiom, ex) in d.get("examples", {}).items():
            example.setdefault(h, (idiom, ex))
        for usr, f in d["functions"].items():
            hs = f["stmts"]["2"]
            count.update(hs)
            by_usr.setdefault(usr, set()).update(hs)
    chosen = [h for h, _ in count.most_common() if h in example][:top]
    # declarations of the functions the examples call, so the translation uses the skeleton's names
    idx = json.load(open(os.path.join(fill.B, "skeleton_index.json")))
    by_short = {}
    for f in idx["functions"].values():
        by_short.setdefault(f["cpp"].split("::")[-1], []).append(f)
    names = set()
    for h in chosen:
        names |= set(re.findall(r"\b([A-Za-z_]\w*)\s*\(", example[h][1]))
    decls = sorted({f["decl"].strip().splitlines()[-1] for n in names for f in by_short.get(n, [])[:2]})
    items = "\n".join(f"{i + 1}. {example[h][1]}" for i, h in enumerate(chosen))
    prompt = ("Translate each numbered C++ statement of EnergyPlus into one Mojo statement (or a few lines), "
              "following the rules. Names are those of the statement (state -> p_state for the EnergyPlusData "
              "parameter; a local or parameter keeps its name with p_ for parameters only when it is a parameter: "
              "here treat `state` as the parameter p_state and every other name as a local). Reply with exactly "
              "the same numbering, one item per number, Mojo only, no fences.\n\n"
              f"Skeleton declarations of the functions called:\n" + "\n".join(decls) + f"\n\nStatements:\n{items}")
    s = {"temperature": 0.0, "seed": 0, "max_tokens": 8000}
    text, usage, finish = api_run.call(model, "none", prompt, None, s, (), fill.RULES)
    open(os.path.join(fill.B, "idioms-prompt.txt"), "w").write(prompt)
    open(os.path.join(fill.B, "idioms-reply.txt"), "w").write(text or "")
    mojo = {}
    cur = None
    for line in (text or "").splitlines():
        m = re.match(r"^(\d+)\.\s?(.*)$", line)
        if m and 1 <= int(m.group(1)) <= len(chosen):
            cur = int(m.group(1))
            mojo[cur] = [m.group(2)]
        elif cur and line.strip():
            mojo[cur].append(line)
    idioms = {h: {"rank": i + 1, "count": count[h], "idiom": example[h][0], "cpp": example[h][1],
                  "mojo": "\n".join(mojo.get(i + 1, [])).strip()} for i, h in enumerate(chosen)}
    keep = set(chosen)
    out = {"model": model, "cost_usd": (usage or {}).get("cost_usd"), "idioms": idioms,
           "by_usr": {u: sorted(hs & keep) for u, hs in by_usr.items() if hs & keep}}
    json.dump(out, open(os.path.join(fill.B, "idioms.json"), "w"), indent=1)
    missing = [i + 1 for i in range(len(chosen)) if not idioms[chosen[i]]["mojo"]]
    print(f"{len(chosen)} idioms, {len(out['by_usr'])} functions use at least one; "
          f"untranslated items {missing}; ${out['cost_usd']}")


if __name__ == "__main__":
    main()
