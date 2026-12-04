import json,glob,collections,sys,os
sys.path.insert(0,"evolve/whole")
import fill,replay
B="evolve/whole/.build/"
h=json.load(open(B+"sft/heldout_ids.json")); ids=set(h["ids"])
p=set(open(B+"fill/pick150.txt").read().replace(","," ").split())
store=json.load(open(B+"bodies.json")); print("store",len(store))
idx=json.load(open(B+"skeleton_index.json"))["functions"]
rows=[json.loads(l) for l in open(B+"sft/ep_fill_all.jsonl")]
t={r["meta"]["id"]:r["meta"]["tier"] for r in rows if r["meta"]["kind"]=="translate"}
us=[k for k in t if replay.usable(k,8)]
print("in set",len(t),"with usable cases",len(us),"of which verified",sum(t[k]=="verified" for k in us))
print("compiled without cases",sum(1 for k in t if t[k]=="compiled" and k not in set(us)))
print("store keys outside held/pick", len([k for k in store if k not in ids and k not in p]))
nb=[k for k in idx if k not in store and k not in ids and k not in p and fill.cpp_body(fill.cpp_text(idx[k])) and replay.usable(k,8)]
print("no stored body, usable cases, not held",len(nb))
for d in sorted(glob.glob(B+"fill/pt-ft-*-c")):
    r=json.load(open(d+"/result.json")) if os.path.exists(d+"/result.json") else {}
    pk=r.get("pick",[]);print(d.split("/")[-1],len(pk),"in held",len(set(pk)&ids),"pick150",len(set(pk)&p),"in store",len(set(pk)&set(store)))
