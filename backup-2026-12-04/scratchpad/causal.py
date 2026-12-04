import json, torch
from transformers import AutoModelForCausalLM, AutoTokenizer, BitsAndBytesConfig
M = "google/gemma-4-12b-it"
tok = AutoTokenizer.from_pretrained(M, local_files_only=True)
m = AutoModelForCausalLM.from_pretrained(M, device_map={"": 0}, dtype=torch.bfloat16, local_files_only=True,
    quantization_config=BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4", bnb_4bit_compute_dtype=torch.bfloat16, bnb_4bit_use_double_quant=True))
print(type(m).__name__, m.config._attn_implementation)
rows = [json.loads(l) for l in open("saves/sft-data/ep_fill_all_v5.jsonl", encoding="utf-8")]
done = 0
for r in rows[5::150]:
    p = tok(tok.apply_chat_template([{"role": "system", "content": r["system"]}, {"role": "user", "content": r["instruction"]}], tokenize=False, add_generation_prompt=True, enable_thinking=False), add_special_tokens=False)["input_ids"]
    c = tok(r["output"] + "<turn|>\n", add_special_tokens=False)["input_ids"]
    if len(p) + len(c) > 3000 or len(c) < 40: continue
    x = torch.tensor([p + c]).cuda()
    for mode in ("eval", "train"):
        getattr(m, mode)()
        with torch.no_grad():
            h = m(input_ids=x, use_cache=False, logits_to_keep=len(c) + 1).logits[0, :-1].float()
            y = x.clone(); y[0, -20:] = tok("zebra", add_special_tokens=False)["input_ids"][0]
            g = m(input_ids=y, use_cache=False, logits_to_keep=len(c) + 1).logits[0, :-1].float()
        t = torch.tensor(c).cuda()
        lp = h.log_softmax(-1); acc = (h.argmax(-1) == t).float().mean().item()
        nll = -lp.gather(1, t[:, None]).mean().item()
        cut = len(c) - 22
        print(mode, r["meta"]["id"], "answer", len(c), f"acc {acc:.3f} nll {nll:.3f}", "logit change before the edit", (h[:cut] - g[:cut]).abs().max().item())
    done += 1
    if done == 4: break
