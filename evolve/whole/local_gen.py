"""Runs on Windows: answers the prompts fill.py wrote (--prompts-only) with a model served by llama.cpp's
llama-server on localhost, 4 requests at a time, and writes reply-r<round>-<id>.txt for fill.py --replies.
The server stays bound to 127.0.0.1; WSL cannot reach it, so the files carry the traffic. Times every call.

Start the server first, in PowerShell: the CUDA llama-server that Ollama installs (an Ollama update can replace
it). 65536 tokens over 4 slots is 16384 per request:

    $o = "$env:LOCALAPPDATA\\Programs\\Ollama\\lib\\ollama"
    $env:GGML_BACKEND_PATH = "$o\\cuda_v13\\ggml-cuda.dll"; $env:PATH = "$o\\cuda_v13;$o;$env:PATH"
    & "$o\\llama-server.exe" -m <model>.gguf --host 127.0.0.1 --port 8081 -ngl 99 -np 4 -c 65536 -fa on --jinja --reasoning-format none --no-webui --spec-type draft-mtp --model-draft $d --spec-draft-ngl 99 --spec-draft-n-max 3

$d is the drafter (gemma4-assistant, 465 MB) that comes with Ollama's gemma4:12b and may go when that model does:

    $d = "$env:USERPROFILE\\.ollama\\models\\blobs\\sha256-7008a656050bed18f6741406a631e83fa75ee1a02308f2e4f40d978cfbb3ce4b"

With 4 slots, repeat runs differ on a few replies even at temperature 0 and seed 0, and on more with the drafter
(22 of 30 the same in two runs, against 30 of 30 and 28 of 30 without): leave the last four options off for scores
that are to be compared.

    python -I local_gen.py <prompt dir> <reply dir> <part of the served GGUF's path> [--round 0]
"""
import concurrent.futures as cf, glob, json, os, sys, time, urllib.request

URL, SLOTS = "http://127.0.0.1:8081", 4
src, dst, model = sys.argv[1], sys.argv[2], sys.argv[3]
rnd = sys.argv[sys.argv.index("--round") + 1] if "--round" in sys.argv else "0"
# the server answers with whatever it loaded, whatever the request names: stop if that is another model
props = json.load(urllib.request.urlopen(URL + "/props", timeout=30))
if model not in props["model_path"] or props["total_slots"] != SLOTS:
    sys.exit(f"the server holds {props['model_path']} with {props['total_slots']} slots, not {model} with {SLOTS}")
os.makedirs(dst, exist_ok=True)
system = open(os.path.join(src, "system.txt"), encoding="utf-8").read()
files = sorted(glob.glob(os.path.join(src, f"prompt-r{rnd}-*.txt")))


def key(f):
    return os.path.basename(f)[len(f"prompt-r{rnd}-"):-4]


def reply_path(f):
    return os.path.join(dst, f"reply-r{rnd}-{key(f)}.txt")


def one(f):
    body = {"model": model, "temperature": 0, "seed": 0, "max_tokens": 4000,
            "chat_template_kwargs": {"enable_thinking": False},
            "messages": [{"role": "system", "content": system},
                         {"role": "user", "content": open(f, encoding="utf-8").read()}]}
    t0 = time.time()
    req = urllib.request.Request(URL + "/v1/chat/completions", data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    try:
        r = json.load(urllib.request.urlopen(req, timeout=1200))
        # the empty thought Gemma 4 opens with, kept in the text by --reasoning-format none
        text = r["choices"][0]["message"]["content"].removeprefix("<|channel>thought\n<channel|>")
        entry = {"id": key(f), "s": round(time.time() - t0, 2), "in": r["usage"]["prompt_tokens"],
                 "out": r["usage"]["completion_tokens"]}
    except Exception as e:  # noqa: BLE001 - a failed call is recorded, not fatal
        text, entry = "", {"id": key(f), "s": round(time.time() - t0, 2), "error": str(e)[:200]}
    open(reply_path(f), "w", encoding="utf-8").write(text)
    return entry


todo = [f for f in files if not os.path.exists(reply_path(f))]
log, t_all = [], time.time()
with cf.ThreadPoolExecutor(SLOTS) as ex:
    for i, entry in enumerate(ex.map(one, todo)):
        log.append(entry)
        if i % 10 == 0:
            print(f"{i + 1}/{len(todo)} {entry}", flush=True)
json.dump({"model": props["model_path"], "slots": SLOTS, "seconds": round(time.time() - t_all, 1), "calls": log},
          open(os.path.join(dst, "local_gen.json"), "w"), indent=1)
print(f"done: {len(log)} calls, {sum('error' in x for x in log)} failed, in {time.time() - t_all:.0f} s")
