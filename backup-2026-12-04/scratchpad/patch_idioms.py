import os
p = os.path.expanduser("~/github/mojo-anything/evolve/whole/fill.py")
f = open(p).read()


def sub(o, n):
    global f
    assert f.count(o) == 1, (f.count(o), o)
    f = f.replace(o, n)


sub('RULES = """You translate', 'RULES_HEAD = """You translate')
sub('""" + "\\n\\n" + open(os.path.join(HERE, "idioms.md")).read()',
    '"""\nRULES = RULES_HEAD + "\\n\\n" + open(os.path.join(HERE, "idioms.md")).read()')
sub("    global CTX, ANON, LOCAL\n", "    global CTX, ANON, LOCAL, RULES\n    if opt(\"--idioms\", \"current\") == \"none\":\n        RULES = RULES_HEAD\n")
open(p, "w").write(f)
