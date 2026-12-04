"""Claude usage of this session and its subagents, one count per API response (message id)."""
import glob, json, os, sys
from collections import defaultdict

root = r"C:\Users\bart\.claude\projects\C--Github-ModelTok-mojo-anything"
sid = "685f2cd0-d081-442b-abbd-4aa6543edaf3"
since = sys.argv[1] if len(sys.argv) > 1 else ""  # ISO timestamp lower bound
PRICE = {"opus": (4, 20, 0.20), "sonnet": (3, 15, 0.30), "haiku": (1, 5, 0.10)}  # in, out, cache read per M
files = {"main": [os.path.join(root, sid + ".jsonl")],
         "subagents": glob.glob(os.path.join(root, sid, "subagents", "**", "*.jsonl"), recursive=True)}
tot = defaultdict(lambda: defaultdict(float))
for who, fs in files.items():
    seen = set()
    for f in fs:
        for line in open(f, encoding="utf-8"):
            try:
                j = json.loads(line)
            except ValueError:
                continue
            m = j.get("message") or {}
            u = m.get("usage")
            if not u or j.get("type") != "assistant" or (since and j.get("timestamp", "") < since):
                continue
            mid = m.get("id") or j.get("uuid")
            if mid in seen:
                continue
            seen.add(mid)
            model = m.get("model", "")
            fam = next((k for k in PRICE if k in model), None)
            if fam is None:
                continue
            pi, po, pr = PRICE[fam]
            t = tot[(who, fam)]
            t["calls"] += 1
            t["in"] += u.get("input_tokens", 0)
            t["cw"] += u.get("cache_creation_input_tokens", 0)
            t["cr"] += u.get("cache_read_input_tokens", 0)
            t["out"] += u.get("output_tokens", 0)
            t["usd"] += (u.get("input_tokens", 0) * pi + u.get("cache_creation_input_tokens", 0) * pi * 2
                         + u.get("cache_read_input_tokens", 0) * pr + u.get("output_tokens", 0) * po) / 1e6
g = 0
for (who, fam), t in sorted(tot.items()):
    g += t["usd"]
    print(f"{who:10} {fam:7} calls {int(t['calls']):5}  in {t['in']/1e6:6.2f}M  cw {t['cw']/1e6:6.2f}M  "
          f"cr {t['cr']/1e6:7.1f}M  out {t['out']/1e6:5.2f}M  ${t['usd']:8.2f}")
print(f"total ${g:.2f}")
