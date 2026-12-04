import json, sys
fn = sys.argv[1] if len(sys.argv) > 1 else "EnergyPlus::ExtendedHI::find_eqvar_phi"
for l in open(f"evolve/swarm/slices/extended_hi/cases/{fn}.jsonl"):
    c = json.loads(l)
    if c["args"][1] == 280.0 and c["args"][2] == 0.0:
        for k in c["calls"]:
            print(k["fn"].split("::")[-1], k["caller"].split("::")[-1], k["args"], k["out"], k["evals"][:1], k["args_after"])
        break
