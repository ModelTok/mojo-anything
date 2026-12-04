import os
p = os.path.expanduser("~/github/mojo-anything/evolve/dashboard.py")
f = open(p).read()


def sub(o, n):
    global f
    assert f.count(o) == 1, (f.count(o), o)
    f = f.replace(o, n)


sub('''    d = d[d.passed]
''', '''    d = d[d.passed | (d.agent == "local")]
''')
sub('value=True, help="A failed run\'s efficiency and length are not comparable")',
    'value=True, help="A failed run\'s efficiency and length are not comparable. Local runs stay, marked ✕ when failed.")')
sub("doc = json.load(open(RUNS, encoding=\"utf-8\"))\n    rows = []\n", '''doc = json.load(open(RUNS, encoding="utf-8"))
    rows = []
''')
sub('''            ported_pct=k.get(''', '''            cases_pct=cases_pct(i.get("results")),
            ported_pct=k.get(''')
sub('''AXES = {
''', '''AXES = {
    "cases_pct": "cases passed (%)",
''')
sub('''@st.cache_data
def load''', '''def cases_pct(results):
    """Recorded cases passed, a unit that does not compile counting all of its own as failed (search.py's measure)."""
    if not results:
        return None
    cases = json.load(open(os.path.join(EV, "split.json"), encoding="utf-8"))["cases"]
    total = sum(cases.get(n) or r.get("total") or 0 for n, r in results.items())
    return 100 * sum(r.get("passed") or 0 for r in results.values()) / total if total else None


@st.cache_data
def load''')
open(p, "w").write(f)
