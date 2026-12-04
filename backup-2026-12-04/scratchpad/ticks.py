import re
import sys

s = open(sys.argv[1], encoding="utf-8").read()
t = re.sub(r"<pre.*?</pre>", "", s, flags=re.S)
for m in re.finditer("`", t):
    print(repr(t[max(0, m.start() - 60):m.start() + 30]))
