p = r"C:\Github\ModelTok\transpilers\scripts\sft\train_gemma4_fill.py"
f = open(p, encoding="utf-8", newline="").read()
crlf = "\r\n" in f
f = f.replace("\r\n", "\n")


def sub(o, n):
    global f
    assert f.count(o) == 1, (f.count(o), o)
    f = f.replace(o, n)


sub('''      --memtest        two steps on the longest rows, print the peak GPU memory, save nothing
''', '''      --memtest        two steps (16 rows) on the longest rows, print the peak GPU memory, save nothing
      --resume         continue from the last checkpoint in --out (one is saved every 40 steps)
''')
sub('("--memtest", {"action": "store_true"}),', '("--memtest", {"action": "store_true"}), ("--resume", {"action": "store_true"}),')
sub('if os.path.exists(o.out) and not o.memtest:', 'if os.path.exists(o.out) and not (o.memtest or o.resume):')
sub('''import torch  # noqa: E402
''', '''import torch  # noqa: E402
import trl.kernels.chunked_logprob as chunked  # noqa: E402
''')
sub('TURN_END = ', '''# the loss makes float32 tiles of this many answer tokens by the vocabulary; the default of 4096 ran out of memory on long answers
chunked.TOKEN_CHUNK_SIZE = 128
TURN_END = ''')
sub('key=lambda x: -x["n"])[:2]', 'key=lambda x: -x["n"])[:16]')
sub('gradient_accumulation_steps=1 if o.memtest else 8,', 'gradient_accumulation_steps=8, torch_empty_cache_steps=1,')
sub('save_strategy="no" if o.memtest else "epoch",', 'save_strategy="no" if o.memtest else "steps", save_steps=40, save_total_limit=2,')
sub('trainer.train()\n', 'trainer.train(resume_from_checkpoint=o.resume or None)\n')
open(p, "w", encoding="utf-8", newline="").write(f.replace("\n", "\r\n") if crlf else f)
