"""Prints the OpenRouter account's credits and usage (GET /api/v1/credits), so spend is measured,
not only summed from our logs (a killed run writes no log). Never prints the key."""
import json, os, sys, urllib.request

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import api_run  # noqa: E402

req = urllib.request.Request("https://openrouter.ai/api/v1/credits",
                             headers={"Authorization": "Bearer " + api_run.api_key()})
d = json.load(urllib.request.urlopen(req, timeout=30))["data"]
print(f"total credits ${d['total_credits']:.4f}, total usage ${d['total_usage']:.4f}, "
      f"left ${d['total_credits'] - d['total_usage']:.4f}")
