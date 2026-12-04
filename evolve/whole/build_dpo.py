"""Preference pairs for train_gemma4_fill.py --dpo: one prompt, the stored body, and a wrong one. No API, no model.

    python3 evolve/whole/build_dpo.py --check <fill run> --replies <dir> [--sft .build/sft/ep_fill_all.jsonl] [--out .build/sft/ep_fill_dpo.jsonl]

--check is a `fill.py --raw --repair 0 --no-store --replies <dir>` run over the translate prompts of --sft, made with
the model that is to be trained further. Rejected sides, at most PER_FN per function:
  model   its reply, when it did not compile or does nothing where the C++ does something
  round   a body an earlier run had to repair (saved repair prompts): it did not compile either
Chosen is always the SFT target, so held-out and excluded functions, and bodies wrong in replay, stay out. A pair
whose sides are the same code is dropped. Formatting is not a reason to reject: only failed bodies are.
"""
import collections, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_sft, fill  # noqa: E402

PER_FN = 2
B = fill.B


def opt(k, d):
    return sys.argv[sys.argv.index(k) + 1] if k in sys.argv else d


def main():
    idx = json.load(open(os.path.join(B, "skeleton_index.json")))["functions"]
    rows = {}
    for line in open(opt("--sft", os.path.join(B, "sft", "ep_fill_all.jsonl"))):
        r = json.loads(line)
        if r["meta"]["kind"] == "translate":
            rows[r["meta"]["id"]] = r
    run = json.load(open(os.path.join(opt("--check", ""), "result.json")))
    missing = set(rows) - set(run["pick"])
    bad = {k for k in set(rows) & set(run["errors"]) if "not checked" not in run["errors"][k]}
    rejected, why = collections.defaultdict(list), collections.Counter()
    for k in sorted(bad, key=lambda k: int(k[1:])):
        p = os.path.join(opt("--replies", ""), f"reply-r0-{k}.txt")
        body = fill.extract(open(p).read(), idx[k]) if os.path.exists(p) else None
        if body is None:
            why["no def in the reply"] += 1
        else:
            rejected[k].append(("model", body))
    for name in build_sft.RUNS:
        for rnd in (1, 2):
            for k in rows:
                p = os.path.join(B, "fill", name, f"prompt-r{rnd}-{k}.txt")
                prev = build_sft.split_errors(open(p).read()) if os.path.exists(p) else None
                if prev:
                    rejected[k].append(("round", prev[0].splitlines()))
    out, tab = [], collections.Counter()
    for k, cand in sorted(rejected.items(), key=lambda x: int(x[0][1:])):
        r, seen = rows[k], set()
        want = fill.extract(r["output"], idx[k])
        for src, body in cand:
            key = tuple(build_sft.strip(body))
            if key == tuple(build_sft.strip(want)):
                why["same code as the chosen side"] += 1
            elif key in seen or not key:
                why["duplicate"] += 1
            elif len(seen) >= PER_FN:
                why[f"more than {PER_FN} for a function"] += 1
            else:
                seen.add(key)
                tab[(src, r["meta"]["tier"])] += 1
                out.append({"system": r["system"], "instruction": r["instruction"], "chosen": r["output"],
                            "rejected": build_sft.answer(idx[k], body), "meta": dict(r["meta"], source=src)})
    with open(opt("--out", os.path.join(B, "sft", "ep_fill_dpo.jsonl")), "w") as fh:
        for r in out:
            fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(f"{len(rows)} functions, {len(missing)} not in the check, {len(bad)} failed it")
    print("pairs", len(out), dict(tab), "dropped", dict(why))


if __name__ == "__main__":
    main()
