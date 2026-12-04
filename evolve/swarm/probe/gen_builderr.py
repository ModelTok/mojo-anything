import glob, json, os, re, collections

EV = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
msgs = collections.Counter()
shown = 0
for f in sorted(glob.glob(os.path.join(EV, "swarm-gen2", "T*-*", "individual.json"))):
    d = json.load(open(f))
    last = d["rounds"][-1]
    blob = json.dumps(last)
    for m in re.findall(r"error: ([^\\\"]{0,110})", blob):
        msgs[re.sub(r"'[^']*'", "'X'", m)] += 1
    if shown < 1:
        print("round keys:", list(last))
        shown += 1
for m, n in msgs.most_common(25):
    print(n, m)
