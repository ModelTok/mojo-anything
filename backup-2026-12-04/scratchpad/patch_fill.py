import os, shutil
p = os.path.expanduser("~/github/mojo-anything/evolve/whole/fill.py")
f = open(p).read()
old = '    CTX = context if opt("--ctx", "trim") == "full" else context_trim  # trim won the A/B (STRATEGY.md)\n'
new = ('    CTX = context if opt("--ctx", "trim") == "full" else context_trim  # trim won the A/B (STRATEGY.md)\n'
       '    if opt("--ctx", "trim") == "graph":  # trim plus resolved callees and already-ported neighbours (graphctx.py)\n'
       '        import graphctx\n'
       '        CTX = graphctx.make(context_trim, cpp_text)\n')
assert f.count(old) == 1
shutil.copy(p, p + ".before-graphctx")
open(p + ".tmp", "w").write(f.replace(old, new))
os.replace(p + ".tmp", p)
print("patched")
