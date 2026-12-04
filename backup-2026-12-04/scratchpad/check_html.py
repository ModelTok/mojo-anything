"""Tag balance and external-reference check for the cheat sheet."""
import re
import sys
from html.parser import HTMLParser

VOID = {"meta", "br", "img", "link", "input", "hr"}


class P(HTMLParser):
    def __init__(self):
        super().__init__()
        self.stack, self.errs = [], []

    def handle_starttag(self, tag, attrs):
        if tag not in VOID:
            self.stack.append((tag, self.getpos()))

    def handle_endtag(self, tag):
        if not self.stack or self.stack[-1][0] != tag:
            self.errs.append(f"unexpected </{tag}> at {self.getpos()}, open {self.stack[-1] if self.stack else None}")
            return
        self.stack.pop()


s = open(sys.argv[1], encoding="utf-8").read()
p = P()
p.feed(s)
print("errors:", p.errs[:5], "unclosed:", p.stack[:5])
print("external refs:", re.findall(r'(?:src|href)="(?!#)[^"]+"', s))
print("bytes:", len(s.encode()))
print("backticks left in text:", len(re.findall(r"`", re.sub(r"<pre.*?</pre>", "", s, flags=re.S))))
