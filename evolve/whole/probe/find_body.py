"""Print stored bodies whose USR or decl contains a name: python3 probe/find_body.py NAME"""
import json, os, sys

B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".build")
d = json.load(open(os.path.join(B, "bodies.json")))
for k, v in d.items():
    if sys.argv[1] in k or sys.argv[1] in json.dumps(v)[:400]:
        print(k)
        print(json.dumps(v, indent=1))
