"""Group the skeleton's package errors and show source lines for the top groups."""
import collections, os, re, sys

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".build", "skeleton")
log = open(os.path.join(D, "build.log")).read().splitlines()
src = open(os.path.join(D, "pkg", "ep", "__init__.mojo")).read().splitlines()
errs = []
for l in log:
    m = re.match(r"^(.+?):(\d+):(\d+): error: (.*)$", l)
    if m:
        errs.append((m.group(1), int(m.group(2)), m.group(4)))
groups = collections.defaultdict(list)
for f, ln, msg in errs:
    groups[re.sub(r"'[^']*'", "'X'", msg)[:80]].append((f, ln, msg))
n = int(sys.argv[1]) if len(sys.argv) > 1 else 3
for k, v in sorted(groups.items(), key=lambda x: -len(x[1]))[:8]:
    print(f"== {len(v)} {k}")
    for f, ln, msg in v[:n]:
        line = src[ln - 1].strip() if f.endswith("ep/__init__.mojo") and ln <= len(src) else f"({os.path.basename(f)})"
        print(f"   {ln}: {msg[:110]}\n       | {line[:150]}")
