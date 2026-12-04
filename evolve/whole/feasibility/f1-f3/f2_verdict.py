"""Classify one alive-tv output as proven / refuted / timeout / unsupported, from its Summary."""
import re, sys
t = open(sys.argv[1]).read()
num = lambda k: int(m.group(1)) if (m := re.search(rf"(\d+) {k}", t)) else 0
if num("incorrect transformations"): print("refuted")
elif num("failed-to-prove transformations"): print("timeout" if "Timeout" in t else "unsupported")
elif num("Alive2 errors"): print("unsupported")
elif num("correct transformations"): print("proven")
else: print("unsupported")
