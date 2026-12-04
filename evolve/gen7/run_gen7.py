#!/usr/bin/env python3
"""Generation 7: repeats of gen 6's Haiku genomes, Sonnet with no packs, harder C++ units, and the
shortness gene. Stops before the generation's total passes $0.25."""
import json, os, subprocess, sys

EV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(EV)
COMMON = ["--mode", "batch", "--repair", "2", "--max-tokens", "8000", "--budget-usd", "0.10"]
BOTH = ["--pack-core", "--pack-lang"]
SIX = ["--units", "mcp_prompts,codegen_py,codegen_batch,levenshtein,Triangle,parse_positive"]
HARD = ["--units", "merge_sum,Triple,TimeSpan"]
HAIKU, SONNET, DEEPSEEK = "anthropic/claude-haiku-5.5", "anthropic/claude-sonnet-5.5", "deepseek/deepseek-v4.1-flash"
GENOMES = [
    # 1. Is the language pack worth it? Repeats of gen 6's A1 (both packs), A3 (none), A2 (core only).
    ("R1a", HAIKU, "none", BOTH, SIX), ("R1b", HAIKU, "none", BOTH, SIX), ("R1c", HAIKU, "none", BOTH, SIX),
    ("R3a", HAIKU, "none", [], SIX), ("R3b", HAIKU, "none", [], SIX), ("R3c", HAIKU, "none", [], SIX),
    ("R2a", HAIKU, "none", ["--pack-core"], SIX), ("R2b", HAIKU, "none", ["--pack-core"], SIX),
    # 2. Harder C++ units (map, template, operators with negative division).
    ("H1", HAIKU, "none", BOTH, HARD), ("H3", HAIKU, "none", [], HARD), ("H4", DEEPSEEK, "none", BOTH, HARD),
    # 3. The shortness gene on A1.
    ("K1", HAIKU, "none", BOTH + ["--short"], SIX),
    # 4. Sonnet with no packs on gen 6's units, against Haiku with packs.
    ("S0", SONNET, "low", [], SIX),
]
LIMIT = 0.25
spent = 0.0
only = set(sys.argv[1:])
for gid, model, effort, genes, units in GENOMES:
    if only and gid not in only:
        continue
    if spent >= LIMIT - 0.10:
        print(json.dumps(dict(id=gid, skipped=f"generation total {spent:.4f} would pass {LIMIT}")), flush=True)
        continue
    cmd = ["python3", os.path.join(EV, "api_run.py"), "7", gid, "--model", model, "--effort", effort] + COMMON + genes + units
    out = subprocess.run(cmd, capture_output=True, text=True, cwd=REPO)
    line = (out.stdout.strip().splitlines() or [""])[-1]
    try:
        r = json.loads(line)
    except json.JSONDecodeError:
        print(json.dumps(dict(id=gid, model=model, error=(out.stdout + out.stderr)[-400:])), flush=True)
        continue
    spent += r.get("cost_usd") or 0
    print(json.dumps(dict(id=gid, model=model, genes=genes, ok=r["ok"], tokens=r["tokens"], cost=r.get("cost_usd"),
                          results={n: v[:2] for n, v in r["results"].items()},
                          errors={n: v[2][:140] for n, v in r["results"].items() if v[2]})), flush=True)
print(json.dumps(dict(generation_total_usd=round(spent, 4))))
