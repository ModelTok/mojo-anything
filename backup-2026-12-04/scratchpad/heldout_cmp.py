"""Base, first fine-tune and ep_fill v1 on all held-out functions with recorded cases (dev and test halves),
in two setups: base and 'repair 2, keep best'. No training row comes from these files. Uses fill_search.run_setup.
    uv run --no-project --with optuna python -u heldout_cmp.py
"""
import importlib.util, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
FS = "//wsl.localhost/Ubuntu-24.04/home/bart/github/mojo-anything/evolve/fill_search.py"
spec = importlib.util.spec_from_file_location("fill_search", FS)
s = importlib.util.module_from_spec(spec)
spec.loader.exec_module(s)

MODELS = {"base": {"gguf": "C:/Users/bart/.ollama/models/blobs/sha256-bb722270d54346adc198f213851dbe0207e87c3ecf2a0aff4d92262726215391"},
          "ft": {"gguf": "C:/Github/ModelTok/transpilers/saves/gemma-4-12b-it/gemma4-12b-mojo-ft-Q4_K_M.gguf"},
          "epfill": {"gguf": "C:/Github/ModelTok/transpilers/saves/gemma-4-12b-it/gemma4-12b-epfill-v1-Q4_K_M.gguf"}}
SETUPS = {"base": {}, "repair 2, keep best": {"repair": 2, "keep_best": True},
          "graph": {"ctx": "graph"}, "graph, repair 2, keep best": {"ctx": "graph", "repair": 2, "keep_best": True}}
OUT = os.path.join(HERE, "heldout_cmp.json")

_generate = s.generate


def generate(prompts, out, gguf, rnd):
    """A prompt longer than a slot's 16k context gets HTTP 400 from every model alike: no reply, counted as not compiled."""
    try:
        return _generate(prompts, out, gguf, rnd)
    except RuntimeError as e:
        doc = json.load(open(os.path.join(out, "local_gen.json"), encoding="utf-8"))
        print("  ", e, [c["id"] for c in doc["calls"] if "error" in c], flush=True)
        return doc["seconds"]


s.generate = generate
ids = s.functions(0, False) + s.functions(0, True)
print(len(ids), "held-out functions with recorded cases", flush=True)
done = json.load(open(OUT)) if os.path.exists(OUT) else {}
if s.port_busy():
    sys.exit("port 8081 is busy")
for m in MODELS:
    todo = [k for k in SETUPS if f"{m}/{k}" not in done]
    if not todo:
        continue
    srv, shared = s.Server(MODELS[m]["gguf"]), {}
    try:
        for k in todo:
            p = dict(s.BASE, model=m, **SETUPS[k])
            res = s.run_setup(f"cmp-{m}-{k.replace(' ', '').replace(',', '-')}", p, ids, MODELS, srv=srv, shared=shared)
            done[f"{m}/{k}"] = res
            json.dump(done, open(OUT, "w"), indent=1)
            st = list(res["status"].values())
            print(json.dumps({"model": m, "setup": k, "correct": st.count("pass"), "compile": res["rounds"][-1], "of": len(ids),
                              "gpu_s": round(res["seconds"])}), flush=True)
    finally:
        srv.close()
