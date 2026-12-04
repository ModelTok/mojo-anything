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
lens = sorted((tok.apply_chat_template([{"role": "user", "content": u}, {"role": "assistant", "content": a}], tokenize=False)) and 0 or len(tok(tok.apply_chat_template([{"role": "user", "content": u}, {"role": "assistant", "content": a}], tokenize=False), add_special_tokens=False)["input_ids"]) for u, a in rows)
n = len(lens)
print("examples", n, "p50", lens[n // 2], "p90", lens[int(n * .9)], "p99", lens[int(n * .99)], "max", lens[-1],
      ">1024", sum(l > 1024 for l in lens), ">2048", sum(l > 2048 for l in lens))

from transformers import AutoConfig
import re
print(json.dumps(AutoConfig.from_pretrained(M).text_config.to_dict())[:600])


