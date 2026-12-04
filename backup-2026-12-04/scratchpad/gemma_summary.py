"""What the local Gemma fill runs compiled, split by what the bodies hold, for evolve/dashboard.py. No model calls.

    python3 evolve/whole/gemma_summary.py      (in WSL; writes .build/gemma_results.json)

A compiling body is `real` (it has code), `pass_right` (bare `pass` and the C++ body is empty) or `pass_wrong` (bare
`pass` where the C++ does something). `template` and `autofix` are the real bodies that came from a template or were
repaired by autofix.py (new gate only). Compiling is not correct: nothing here is replayed.
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fill  # noqa: E402

# folder of the checked run, label, gate, seconds of generation (None: made another way or not timed for all 150)
RUNS = [
    ("local-gemma4-check", "base, Ollama", "old", None),
    ("local-gemma4-base-cuda-check", "base, CUDA", "old", 483.5),
    ("local-gemma4-ft-check", "fine-tune, HF", "old", None),
    ("local-gemma4-ft-ollama-check", "fine-tune, Ollama", "old", 1114.2),
    ("local-gemma4-ft-cuda-check", "fine-tune, CUDA", "old", 379.6),
    ("local-gemma4-ft-mtp-check", "fine-tune, CUDA + MTP", "old", 248.8),
    ("gate-base-cuda", "base, CUDA", "new", 483.5),
    ("gate-ft-cuda", "fine-tune, CUDA", "new", 379.6),
    ("gate-ft-mtp", "fine-tune, CUDA + MTP", "new", 248.8),
]


def main():
    idx = json.load(open(os.path.join(fill.B, "skeleton_index.json")))["functions"]
    out = []
    for run, label, gate, secs in RUNS:
        d = os.path.join(fill.B, "fill", run)
        if not os.path.exists(os.path.join(d, "result.json")):
            continue  # still running
        res = json.load(open(os.path.join(d, "result.json")))
        n = dict.fromkeys(("real", "pass_right", "pass_wrong", "template", "autofix"), 0)
        for k in res["compiled"]:
            body = res.get("bodies", {}).get(k) or fill.extract(open(os.path.join(d, f"reply-r0-{k}.txt")).read(), idx[k])
            code = [x for x in (l.split("#")[0].strip() for l in body) if x and not re.fullmatch(r'""".*"""', x)]
            bare = code in ([], ["pass"])
            kind = "real" if not bare else "pass_wrong" if fill.cpp_body(fill.cpp_text(idx[k])) else "pass_right"
            n[kind] += 1
            if kind == "real":
                n["template"] += k in res.get("templated", [])
                n["autofix"] += k in res.get("autofixed", {})
        out.append(dict(run=run, label=label, gate=gate, seconds=secs, sent=len(res["pick"]), compiled=len(res["compiled"]), **n))
    json.dump(out, open(os.path.join(fill.B, "gemma_results.json"), "w"), indent=1)
    for r in out:
        print(r)


if __name__ == "__main__":
    main()
