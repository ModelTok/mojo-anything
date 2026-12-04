import json, os
E = os.path.expanduser("~/github/mojo-anything/evolve")
ho = json.load(open(f"{E}/whole/.build/sft/heldout_ids.json"))
print(type(ho), len(ho), list(ho)[:3] if not isinstance(ho, dict) else list(ho.items())[:2])
