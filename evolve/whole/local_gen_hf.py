"""Runs on Windows: like local_gen.py, but answers the prompts with a Hugging Face model (4-bit) and an
optional LoRA adapter, greedy decoding. Writes reply-r<round>-<id>.txt for fill.py --replies.

    python -I local_gen_hf.py <prompt dir> <reply dir> <model id> [--adapter DIR] [--round 0]
"""
import glob, json, os, sys, time

import torch
from transformers import AutoModelForCausalLM, AutoTokenizer, BitsAndBytesConfig

src, dst, model_id = sys.argv[1], sys.argv[2], sys.argv[3]
rnd = sys.argv[sys.argv.index("--round") + 1] if "--round" in sys.argv else "0"
adapter = sys.argv[sys.argv.index("--adapter") + 1] if "--adapter" in sys.argv else None
os.makedirs(dst, exist_ok=True)
tok = AutoTokenizer.from_pretrained(model_id)
model = AutoModelForCausalLM.from_pretrained(model_id, device_map="auto", dtype=torch.bfloat16,
    quantization_config=BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4",
        bnb_4bit_compute_dtype=torch.bfloat16, bnb_4bit_use_double_quant=True))
if adapter:
    from peft import PeftModel
    model = PeftModel.from_pretrained(model, adapter)
model.eval()
system = open(os.path.join(src, "system.txt"), encoding="utf-8").read()
files = sorted(glob.glob(os.path.join(src, f"prompt-r{rnd}-*.txt")))
log, t_all = [], time.time()
for i, f in enumerate(files):
    k = os.path.basename(f)[len(f"prompt-r{rnd}-"):-4]
    out = os.path.join(dst, f"reply-r{rnd}-{k}.txt")
    if os.path.exists(out):
        continue
    msgs = [{"role": "system", "content": system},
            {"role": "user", "content": open(f, encoding="utf-8").read()}]
    ids = tok.apply_chat_template(msgs, add_generation_prompt=True, return_tensors="pt",
                                  return_dict=True).to(model.device)
    t0 = time.time()
    with torch.no_grad():
        gen = model.generate(**ids, max_new_tokens=2000, do_sample=False)
    new = gen[0, ids["input_ids"].shape[1]:]
    text = tok.decode(new, skip_special_tokens=True)
    log.append({"id": k, "s": round(time.time() - t0, 2), "in": int(ids["input_ids"].shape[1]), "out": int(new.shape[0])})
    open(out, "w", encoding="utf-8").write(text)
    if i % 10 == 0:
        print(f"{i + 1}/{len(files)} {log[-1]}", flush=True)
json.dump({"model": model_id, "adapter": adapter, "seconds": round(time.time() - t_all, 1), "calls": log},
          open(os.path.join(dst, "local_gen.json"), "w"), indent=1)
print(f"done: {len(log)} calls in {time.time() - t_all:.0f} s")
