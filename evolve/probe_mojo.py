#!/usr/bin/env python3
"""Mojo knowledge probe: one small unit (codegen_batch), no Mojo rules in the system prompt, no
repair. Each model thinks as little as it allows (none if it can, else its lowest effort)."""
import json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import api_run as a

MODELS = ["openai/gpt-6.2-sol", "google/gemini-4-hydrogen", "qwen/qwen4-max", "x-ai/grok-4.7",
          "mistralai/mistral-large-4-0", "moonshotai/kimi-k3.1-pro", "xiaomi/mimo-v2.6-flash", "openai/gpt-6-luna",
          "tencent/hy4", "minimax/minimax-m3.1-flash", "anthropic/claude-sonnet-5.5", "anthropic/claude-haiku-5.5"]
# argv: [prefix] [extra flags...]; e.g. `T --teach` probes the teaching prompt as T1, T2, ...
PREFIX = sys.argv[1] if len(sys.argv) > 1 else "P"
EXTRA = sys.argv[2:]
if PREFIX != "P":
    MODELS = ["openai/gpt-6-luna", "anthropic/claude-haiku-5.5", "minimax/minimax-m3.1-flash", "tencent/hy4",
              "qwen/qwen4-max", "deepseek/deepseek-v4.1-flash", "moonshotai/kimi-k3.1-pro", "xiaomi/mimo-v2.6-flash"]
ORDER = ["none", "minimal", "low", "medium", "high", "xhigh", "max"]
total = 0.0
for n, m in enumerate(MODELS, 1):
    info = a.model_info(m)
    if info is None:
        print(json.dumps(dict(model=m, error="not in OpenRouter's list")))
        continue
    r = info.get("reasoning") or {}
    efforts = r.get("supported_efforts") or []
    effort = next((e for e in ORDER if e in efforts), None) or "default"
    cmd = ["python3", os.path.join(a.EV, "api_run.py"), "5", f"{PREFIX}{n}", "--model", m, "--units", "codegen_batch",
           "--mode", "single", "--no-rules", "--effort", effort, "--max-tokens", "6000", "--budget-usd", "0.03"] + EXTRA
    if "--teach" in EXTRA:
        cmd.remove("--no-rules")   # teaching keeps the base rules and adds teach.md
    out = subprocess.run(cmd, capture_output=True, text=True, cwd=a.REPO)
    line = (out.stdout.strip().splitlines() or [""])[-1]
    try:
        res = json.loads(line)
    except json.JSONDecodeError:
        print(json.dumps(dict(model=m, effort=effort, error=(out.stdout + out.stderr)[-300:])))
        continue
    total += res.get("cost_usd") or 0
    passed, tot, err = res["results"]["codegen_batch"]
    print(json.dumps(dict(id=f"{PREFIX}{n}", model=m, effort=effort, passed=passed, total=tot, tokens=res["tokens"],
                          reasoning=res["usage"]["reasoning"], cost=res.get("cost_usd"), error=(err or "")[:160])))
print("total cost", round(total, 4))
