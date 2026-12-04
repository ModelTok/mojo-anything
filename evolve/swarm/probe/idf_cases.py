"""Prints recorded idf_parser cases of one function: the text at the index, the result, args after."""
import json, os, sys

D = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "slices", "idf_parser", "cases")
blobs = json.load(open(os.path.join(D, "_blobs.json"), encoding="utf-8"))


def res(v):
    if isinstance(v, dict):
        if len(v) == 1 and "$str" in v:
            return blobs[v["$str"]]
        if len(v) == 1 and "$json" in v:
            return res(blobs[v["$json"]])
        return {k: res(x) for k, x in v.items()}
    if isinstance(v, list):
        return [res(x) for x in v]
    return v


for fn in sys.argv[1:]:
    print("==", fn)
    for l in open(os.path.join(D, f"IdfParser::{fn}.jsonl"), encoding="utf-8"):
        c = json.loads(l)
        a = res(c["args"])
        s = a[0] if a and isinstance(a[0], str) else None
        i = a[1] if len(a) > 1 and isinstance(a[1], int) else 0
        where = repr(s[i:i + 16]) if s is not None else json.dumps(a)[:80]
        print(where, "->", json.dumps(res(c["out"]))[:120], "| after", json.dumps(res(c["args_after"]))[-60:],
              "| raised" if c["raised"] else "")
