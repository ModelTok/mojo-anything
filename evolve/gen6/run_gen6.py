#!/usr/bin/env python3
"""Generation 6: eight genomes on all six units (3 Rust, 3 C++); stops before the total passes $0.30."""
import json, os, subprocess, sys

EV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.dirname(EV)
COMMON = ["--mode", "batch", "--repair", "2", "--max-tokens", "8000", "--budget-usd", "0.10"]
BOTH = ["--pack-core", "--pack-lang"]
GENOMES = [
    ("A1", "anthropic/claude-haiku-5.5", "none", BOTH, []),
    ("A2", "anthropic/claude-haiku-5.5", "none", ["--pack-core"], []),
    ("A3", "anthropic/claude-haiku-5.5", "none", [], []),
    ("A4", "deepseek/deepseek-v4.1-flash", "none", BOTH, []),
    ("A5", "minimax/minimax-m3.1-flash", "low", BOTH, []),
    ("A6", "tencent/hy4", "none", BOTH, []),
    ("A7", "xiaomi/mimo-v2.6-flash", "default", BOTH, ["--max-tokens", "16000"]),
    ("A8", "anthropic/claude-sonnet-5.5", "low", BOTH, []),
]
LIMIT = 0.30
spent = 0.0
only = set(sys.argv[1:])
for gid, model, effort, packs, extra in GENOMES:
    if only and gid not in only:
        continue
    if spent >= LIMIT - 0.10:
        print(json.dumps(dict(id=gid, skipped=f"generation total {spent:.4f} would pass {LIMIT}")))
        continue
    cmd = ["python3", os.path.join(EV, "api_run.py"), "6", gid, "--model", model, "--effort", effort] + COMMON + packs + extra
    out = subprocess.run(cmd, capture_output=True, text=True, cwd=REPO)
    line = (out.stdout.strip().splitlines() or [""])[-1]
    try:
        r = json.loads(line)
    except json.JSONDecodeError:
        print(json.dumps(dict(id=gid, model=model, error=(out.stdout + out.stderr)[-400:])))
        continue
    spent += r.get("cost_usd") or 0
    print(json.dumps(dict(id=gid, model=model, packs=packs, ok=r["ok"], tokens=r["tokens"], cost=r.get("cost_usd"),
                          results={n: v[:2] for n, v in r["results"].items()},
                          errors={n: v[2][:140] for n, v in r["results"].items() if v[2]})), flush=True)
print(json.dumps(dict(generation_total_usd=round(spent, 4))))
