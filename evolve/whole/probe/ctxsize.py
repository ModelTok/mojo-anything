"""Offline: characters of full vs trimmed context over all fill candidates (no API calls)."""
import json, os, re, sys, statistics as st
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fill
idx = json.load(open(os.path.join(fill.B, "skeleton_index.json")))
by_short = {}
for f in idx["functions"].values():
    by_short.setdefault(f["cpp"].split("::")[-1], []).append(f)
full, trim = [], []
for k, f in idx["functions"].items():
    cpp = fill.cpp_text(f)
    if not cpp or not f["file"].startswith("src/EnergyPlus/") or len(cpp.splitlines()) > 80:
        continue
    full.append(len(fill.context(f, cpp, idx, by_short)))
    trim.append(len(fill.context_trim(f, cpp, idx, by_short)))
print(f"{len(full)} functions: full mean {st.mean(full):.0f} chars (median {st.median(full):.0f}, max {max(full)}), "
      f"trimmed mean {st.mean(trim):.0f} (median {st.median(trim):.0f}, max {max(trim)}); "
      f"{100 * (1 - sum(trim) / sum(full)):.0f}% less")
