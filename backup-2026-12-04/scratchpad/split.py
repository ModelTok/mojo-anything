"""split.py <bundle> <outdir>: split '### FILE name' sections into files (only rewriting changed ones)."""
import os
import sys

bundle, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
cur, buf, files = None, [], {}
for line in open(bundle, encoding="utf-8"):
    if line.startswith("### FILE "):
        if cur:
            files[cur] = "".join(buf).rstrip("\n") + "\n"
        cur, buf = line[9:].strip(), []
    else:
        buf.append(line)
if cur:
    files[cur] = "".join(buf).rstrip("\n") + "\n"
changed = []
for name, text in files.items():
    p = os.path.join(out, name)
    old = open(p, encoding="utf-8").read() if os.path.exists(p) else None
    if old != text:
        open(p, "w", encoding="utf-8").write(text)
        if name.endswith(".mojo"):
            changed.append(name)
print(" ".join(changed))
