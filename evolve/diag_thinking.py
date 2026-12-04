#!/usr/bin/env python3
"""Why did cheap models think until the cap? One call per setting, saving the whole response
(thinking text included) to evolve/gen4/diag/<id>.json, and a line per call on stdout."""
import json, os, sys, urllib.request, urllib.error
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import api_run as a

UNITS = ["mcp_prompts", "codegen_py", "codegen_batch"]
CASES = [  # id, model, structured, temperature (None = model default)
    ("D1", "anthropic/claude-haiku-5.5", True, None),
    ("D2", "anthropic/claude-haiku-5.5", False, None),
    ("D3", "deepseek/deepseek-v4.1-flash", True, 0.2),
    ("D4", "deepseek/deepseek-v4.1-flash", True, None),
    ("D5", "z-ai/glm-5.3-flash", True, None),
]
out = os.path.join(a.EV, "gen4", "diag")
os.makedirs(out, exist_ok=True)
total = 0.0
for cid, model, structured, temp in CASES:
    _, texts = a.briefs(UNITS, "batch", structured)
    body = dict(model=model, max_tokens=8000, usage={"include": True}, reasoning={"effort": "low"},
                messages=[{"role": "system", "content": [{"type": "text", "text": a.SYSTEM, "cache_control": {"type": "ephemeral"}}]},
                          {"role": "user", "content": texts[0]}])
    if temp is not None:
        body["temperature"] = temp
    if structured:
        body["response_format"] = {"type": "json_schema", "json_schema": a.files_schema(UNITS)}
        body["provider"] = {"require_parameters": True}
    req = urllib.request.Request(a.ENDPOINT, data=json.dumps(body).encode(), method="POST",
                                 headers={"Authorization": "Bearer " + a.api_key(), "Content-Type": "application/json",
                                          "X-Title": "evolve-diag"})
    try:
        with urllib.request.urlopen(req, timeout=900) as r:
            resp = json.load(r)
    except urllib.error.HTTPError as e:
        print(cid, model, "HTTP", e.code, e.read().decode()[:300])
        continue
    json.dump(dict(request={k: v for k, v in body.items() if k != "messages"}, response=resp),
              open(os.path.join(out, cid + ".json"), "w"), indent=1)
    c = resp["choices"][0]
    m = c["message"]
    u = resp.get("usage", {})
    think = m.get("reasoning") or ""
    lines = [l.strip() for l in think.splitlines() if l.strip()]
    distinct = len(set(lines)) / len(lines) if lines else 1
    cost = u.get("cost") or 0
    total += cost
    print(json.dumps(dict(id=cid, model=model, structured=structured, temperature=temp, provider=resp.get("provider"),
                          finish=c.get("finish_reason"), prompt=u.get("prompt_tokens"), completion=u.get("completion_tokens"),
                          reasoning_tokens=(u.get("completion_tokens_details") or {}).get("reasoning_tokens"),
                          content_chars=len(m.get("content") or ""), thinking_chars=len(think),
                          distinct_line_share=round(distinct, 3), cost=cost)))
    print("   thinking tail:", think[-400:].replace("\n", " | "))
print("total cost", round(total, 5))
