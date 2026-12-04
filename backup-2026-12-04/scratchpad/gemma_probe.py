import json, sys, collections
import torch
from transformers import AutoTokenizer, AutoModelForCausalLM, BitsAndBytesConfig

M = "google/gemma-4-12b-it"
D = r"C:\Github\ModelTok\transpilers\data\sft\cpp_mojo"
tok = AutoTokenizer.from_pretrained(M)
rows = []
for line in open(D + r"\train_translation_v2_mojo12.jsonl", encoding="utf-8"):
    if line.strip():
        r = json.loads(line)
        u = (r.get("system", "") + "\n\n" + r["instruction"]).strip()
        if r.get("input"): u += "\n\n" + r["input"]
        rows.append((u, r["output"]))
for r in json.load(open(D + r"\mojo_acquisition_mojo12.json", encoding="utf-8")):
    u = r["instruction"] + ("\n\n" + r["input"] if r.get("input") else "")
    rows.append((u, r["output"]))
lens = sorted(len(tok.apply_chat_template([{"role": "user", "content": u}, {"role": "assistant", "content": a}], tokenize=True)) for u, a in rows)
n = len(lens)
print("examples", n, "p50", lens[n // 2], "p90", lens[int(n * .9)], "p99", lens[int(n * .99)], "max", lens[-1],
      ">1024", sum(l > 1024 for l in lens), ">2048", sum(l > 2048 for l in lens))

model = AutoModelForCausalLM.from_pretrained(M, device_map="auto", dtype=torch.bfloat16, low_cpu_mem_usage=True,
    quantization_config=BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4",
        bnb_4bit_compute_dtype=torch.bfloat16, bnb_4bit_use_double_quant=True))
print(type(model).__name__, "VRAM GB", round(torch.cuda.memory_allocated() / 1e9, 2))
tops = collections.Counter()
for name, mod in model.named_modules():
    if isinstance(mod, torch.nn.Linear) or "Linear" in type(mod).__name__:
        tops[".".join(name.split(".")[:3])] += 1
for k, v in tops.most_common(): print(v, k)
print([n for n, _ in model.named_modules() if n.count(".") <= 2][:40])
