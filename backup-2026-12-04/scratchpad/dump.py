import html
import re
import sys

s = open(sys.argv[1], encoding="utf-8").read()
for m in re.finditer(r'<pre class="code mojo">(.*?)</pre>', s, flags=re.S):
    print(html.unescape(re.sub(r"<[^>]+>", "", m.group(1))))
    print("-----")
