import json, glob, os, sys, collections, datetime as dt
root = sys.argv[1]; mins = int(sys.argv[2])
cut = dt.datetime.now(dt.timezone.utc) - dt.timedelta(minutes=mins)
files = [root + ".jsonl"] + glob.glob(os.path.join(root, "**", "*.jsonl"), recursive=True)
tot = collections.defaultdict(collections.Counter); seen = set()
P = {"claude-opus-5-5": (4, 8, 0.2, 20), "claude-sonnet-5-5": (2, 4, 0.1, 10), "claude-haiku-5-5": (0.1, 0.2, 0.01, 0.5)}
for f in files:
    kind = "main" if f == root + ".jsonl" else "subagent:" + os.path.basename(f)[:20]
    for line in open(f, encoding="utf-8", errors="replace"):
        try: d = json.loads(line)
        except Exception: continue
        m = d.get("message") or {}; u = m.get("usage"); ts = d.get("timestamp")
        if not u or d.get("type") != "assistant" or not ts: continue
        if dt.datetime.fromisoformat(ts.replace("Z", "+00:00")) < cut: continue
        key = (m.get("id"), d.get("requestId"))
        if key in seen: continue
        seen.add(key)
        c = tot[(kind, m.get("model"))]; c["calls"] += 1
        for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens"): c[k] += u.get(k, 0) or 0
for (k, mdl), c in sorted(tot.items()):
    p = P.get(mdl, (0, 0, 0, 0))
    usd = (c["input_tokens"]*p[0] + c["cache_creation_input_tokens"]*p[1] + c["cache_read_input_tokens"]*p[2] + c["output_tokens"]*p[3]) / 1e6
    print(k, mdl, c["calls"], "write", c["cache_creation_input_tokens"], "read", c["cache_read_input_tokens"], "out", c["output_tokens"], f"${usd:.2f}")
