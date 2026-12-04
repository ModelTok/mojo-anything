"""Print the stored Mojo body and the C++ source of the given function ids."""
import json, sys
B = "evolve/whole/.build/"
idx = json.load(open(B + "skeleton_index.json"))["functions"]
bodies = json.load(open(B + "bodies.json"))
for fid in sys.argv[1:]:
    f = idx[fid]
    src = open("/home/bart/github/EnergyPlus/" + f["body"]["file"]).read().splitlines()
    s, e = f["body"]["start"], f["body"]["end"]
    print("=====", fid, f["cpp"], f["body"]["file"], s, e)
    print("\n".join(src[max(0, s - 4):e]))
    print("--- mojo:", bodies[fid]["decl"])
    print("\n".join(bodies[fid]["body"]))
