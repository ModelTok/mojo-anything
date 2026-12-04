# Generation 6: Rust and C++ with knowledge packs (2026-11-26)

Six units per genome: 3 Rust (`mcp_prompts`, `codegen_py`, `codegen_batch`; 84 cases) and 3 C++
(`levenshtein`, `Triangle`, `parse_positive`; 34 cases, expected output from g++ `-O1
-ffp-contract=off`). 1,703 source tokens in total. OpenRouter, batch mode (one call per language),
up to 2 repair rounds, 8,000 output tokens per call, $0.10 cap per genome. One sample each.
Generation cost $0.1263; OpenRouter spend to date about $0.31 of $5.

| ID | Model | Packs | Rust | C++ | Tokens | Repairs | Cost | Source ported per token | Length | $ per 1k source tokens |
|---|---|---|---|---|---|---|---|---|---|---|
| **A1** | Haiku 5.5, no thinking | core + lang | 84/84 | 34/34 | 10,822 | 0 | $0.0026 | **15.7%** | 1.48× | **$0.0015** |
| A2 | Haiku 5.5, no thinking | core | 68/84 | 34/34 | 22,047 | 2 | $0.0047 | 7.7% | 1.44× | – (fails) |
| A3 | Haiku 5.5, no thinking | none | 84/84 | 34/34 | 16,402 | 2 | $0.0039 | 10.4% | 1.25× | $0.0023 |
| A4 | DeepSeek v4.1 flash | core + lang | 68/84 | 34/34 | 20,814 | 2 | $0.0042 | 8.2% | 1.15× | – |
| A5 | MiniMax M3.1 flash, low | core + lang | 21/84 | 34/34 | 44,512 | 2 | $0.0117 | 3.8% | 1.64× | – |
| A6 | Tencent hy4 | core + lang | 83/84 | 34/34 | 20,017 | 2 | $0.0208 | 8.5% | 1.53× | – |
| A7 | MiMo v2.6 flash | core + lang | no reply | 34/34 | 21,462 | 0 | $0.0053 | – | – | – |
| A8 | Sonnet 5.5, low | core + lang | 84/84 | 34/34 | 20,222 | 1 | $0.0729 | 8.4% | 1.22× | $0.0428 |

Passing genomes: A1, A3, A8. Within this unit set A1, A3 and A8 are all on the Pareto front
(efficiency against length), and on the cost front too.

## What it shows

- **Haiku 5.5 with both packs is the best setup measured so far**: every case first time, no repair,
  15.7% of the source ported per LLM token, $0.0015 per 1,000 source tokens. Sonnet 5.5 passed too,
  at 28 times the cost per source token.
- **The C++ units do not separate the models**: all eight genomes passed all 34 cases, A7 included.
  They are too easy; the Rust `mcp_prompts` unit (JSON values, Dict references) is where models fail.
- **Packs, one sample each**: both packs (A1) passed with no repair; no packs (A3) passed after 2
  repairs and 52% more tokens; core only (A2) failed `mcp_prompts` on an unused variable even though
  the core pack names that rule. Single samples cannot separate a pack's effect from noise.
- **Failures on `mcp_prompts`**: unused variable under `--Werror` (A2, A5), an `Object` copied
  implicitly (A4), String aliasing in `codegen_py` (A5), one case off (A6), thinking until the cap
  (A7, the same as gen 5).
- **Shortness got no better**: the passing ports are 1.22-1.48 times the source's tokens.

## Measurement notes

- The review fixes came after this run and were applied to all of it alike: re-judging the 25 saved
  C++ candidates with `--fp-mode contract=off` and a stamped cache changed nothing. `first_try_build`
  is unknown for gen 4-6 genomes that needed repairs (recorded after repair before the fix); A1 is
  known to have built first time (no repair round).
- A7's Rust units are "missing from the reply", which counts no cases (0/0) in the per-language total.

## Proposal for generation 7 (about $0.05)

1. Repeat A1 and A3 three times each (Haiku does not take a seed), and A2 twice: is the language
   pack worth its 400-500 prompt tokens, or was A3's repair bill noise? About $0.025.
2. Replace the three C++ units with harder ones from the same frozen set (a map, a template, a
   class with operators), so C++ separates models; rerun A1 and A4 on them. About $0.01.
3. One shortness gene on A1: explicit rules (no type annotations Mojo infers, one-line `if`, no
   blank lines) to pull length under 1.2×. About $0.005.
