"""Summarise compiler errors in ~/github/ep-rec/build.log: one line per error with its location."""
import collections, os, re, sys
log = open(os.path.expanduser("~/github/ep-rec/build.log"), errors="replace").read()
log = re.sub(r"\x1b\[[0-9;]*[mK]", "", log)
errs = re.findall(r"^(/[^:\n]+):(\d+):(\d+): error: (.*)$", log, re.M)
kinds = collections.Counter(e[3] for e in errs)
skip = sys.argv[1] if len(sys.argv) > 1 else "constexpr"
for k, n in kinds.most_common(40):
    print(n, k[:200])
print("---")
for f, l, c, m in errs:
    if skip in m:
        continue
    print(f"{f}:{l}:{c}: {m[:200]}")
