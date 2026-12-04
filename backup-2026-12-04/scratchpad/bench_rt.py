"""Times one runtime on the first N fill prompts at a given concurrency (temperature 0, seed 0).
    python -I bench_rt.py <prompt dir> <ollama|openai> <url> <model> <n> <concurrency> <out json>
"""
import concurrent.futures as cf, glob, json, os, sys, time, urllib.request

src, kind, url, model, n, conc, out = sys.argv[1:8]
n, conc = int(n), int(conc)
system = open(os.path.join(src, "system.txt"), encoding="utf-8").read()
files = sorted(glob.glob(os.path.join(src, "prompt-r0-*.txt")))[:n]


def one(f):
    user = open(f, encoding="utf-8").read()
    msgs = [{"role": "system", "content": system}, {"role": "user", "content": user}]
    if kind == "ollama":
        body = {"model": model, "stream": False, "think": False, "messages": msgs,
                "options": {"temperature": 0, "seed": 0, "num_ctx": 16384, "num_predict": 4000}}
        path = "/api/chat"
    else:
        body = {"model": model, "messages": msgs, "temperature": 0, "seed": 0, "max_tokens": 4000,
                "chat_template_kwargs": {"enable_thinking": False}}
        path = "/v1/chat/completions"
    t0 = time.time()
    req = urllib.request.Request(url + path, data=json.dumps(body).encode(), headers={"Content-Type": "application/json"})
    try:
        r = json.load(urllib.request.urlopen(req, timeout=1200))
    except Exception as e:  # noqa: BLE001 - counted, not fatal
        return {"id": os.path.basename(f)[10:-4], "s": round(time.time() - t0, 2), "out": 0, "text": "", "error": str(e)[:200]}
    if kind == "ollama":
        text, o = r["message"]["content"], r.get("eval_count")
    else:
        text, o = r["choices"][0]["message"]["content"], r["usage"]["completion_tokens"]
    return {"id": os.path.basename(f)[10:-4], "s": round(time.time() - t0, 2), "out": o, "text": text}


t = time.time()
with cf.ThreadPoolExecutor(conc) as ex:
    res = list(ex.map(one, files))
wall = time.time() - t
tok = sum(x["out"] or 0 for x in res)
json.dump({"kind": kind, "model": model, "n": n, "conc": conc, "wall": round(wall, 1), "calls": res}, open(out, "w"), indent=1)
print(f"errors {sum(1 for x in res if x.get('error'))}; {kind} {model} n={n} conc={conc}: wall {wall:.1f} s, {wall / n:.2f} s/fn, out {tok} tok, {tok / wall:.1f} out tok/s")
