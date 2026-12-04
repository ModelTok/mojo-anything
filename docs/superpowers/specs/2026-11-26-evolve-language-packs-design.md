# Evolve: mixed-language benchmark with modular knowledge packs

Date: 2026-11-26. Status: approved 2026-11-26, with the transpilers repo kept read only. Code lives in `evolve/` of the WSL clone
(`~/github/mojo-anything`), which is not committed yet.

## Intent

The generative search in `evolve/` looks for the cheapest LLM setup that ports code to Mojo 1.2
correctly. So far it was judged on three Rust units only. The aim is a setup for migrating code
from any language, so the benchmark gains a second source language (C++), starting small for the
$5 OpenRouter budget (about $4.82 left on 2026-11-26).

Knowledge is modular: a port carries the Mojo 1.2 core plus only the pack for its source
language (Rust to Mojo, C++ to Mojo), and the search measures whether each pack is needed.

## Goals

- Units tagged with their source language; 3 Rust units (today's) and 3 C++ units.
- Knowledge packs: one shared Mojo 1.2 core and one pack per source language, each switchable.
- A C++ judge with the same quality filter as Rust: `mojo build --Werror`, then every case matches.
- KPIs per language and combined, in `runs.json` and the chart.
- Adding a language later means adding units, a judge and a pack; nothing else changes.

## Non-goals

- More C++ units now (the transpilers repo has 54 frozen tasks to grow into later).
- A per-language model router: packs only for now; the model stays one gene.
- A Rust frontend, or porting the transpilers repo's best-of-n, structured repair and post-pass.
  Those become genes in a later generation.

## Anti-goals

- Spending fast: every genome keeps a budget cap; the first generation stays under about $0.30.
- Trusting the transpilers repo's Mojo 1.0 references as the oracle: expected output comes from
  running the original C++.
- Untested teaching: every example in a pack must build with `--Werror` on Mojo 1.2 before use.
- Changing the transpilers repo: it is read only. The three C++ tasks are copied into `evolve/`,
  and their drivers are ported there. The work is running generations and measuring which setup
  ports the most code per token at the lowest cost, not improving tools.

## Constraints

Mojo 1.2 from the clone's pixi environment; g++ 13 in WSL for the C++ oracle; OpenRouter for
models; tokens estimated as characters / 3.5 after removing comments, as today.

## Approaches

1. **Extend `evolve/` (picked).** New units, packs and a C++ judge plug into the existing runner,
   so cost tracking, `runs.json` and the chart keep working and numbers stay comparable.
2. Run C++ through the transpilers repo's `transpile-llm`. Rejected: it records no tokens or
   cost and does not build with `--Werror`, so its numbers would not compare.
3. Move the whole search into the transpilers repo. Rejected: rewrites the runner, judges and
   collector for no gain at this size.

## Design

1. **Knowledge packs** in `evolve/knowledge/`:
   - `mojo-core.md`: language-neutral Mojo 1.2 facts (today's system rules plus the facts in
     `teach.md`).
   - `from-rust.md`: Rust to Mojo mappings (Option, Result and `?`, `&str`/String, Vec, HashMap,
     match, integer types, `format!`) and the Rust example now in `teach.md`.
   - `from-cpp.md`: C++ to Mojo mappings (class/struct with constructors to `struct` with
     `def __init__(out self, ...)`, methods with `mut self`, exceptions to `raises`/`Error`,
     `std::vector` to List, `std::map` to Dict, `T&` to `mut`, operator overloads to dunders,
     templates to parameters, `size_t`/`int` to Int) and one compiled C++ example that is not a
     benchmark unit.
   - `evolve/check_knowledge.py` extracts each pack's Mojo example and builds it with `--Werror`.
2. **Units**: `units.json` entries gain `"lang": "rust" | "cpp"`. The C++ units come from
   `transpilers/data/sft/benchmark/frozen_diverse.jsonl`: `levenshtein` (string),
   `Triangle` (struct with methods) and `parse_positive` (exceptions). Each carries its C++
   source, the exports the Mojo must provide, and its Mojo driver ported to 1.2.
3. **C++ judge** `evolve/eval_cpp.py`: builds the C++ unit with its driver (g++) and records the
   output as expected; builds the candidate with the Mojo driver (`--Werror`) and compares the
   whole output. The task's own Mojo reference, updated to 1.2, must pass first, which checks the
   ported driver.
4. **Runner** (`api_run.py`): the system prompt is assembled from the packs the genome switches
   on (`pack_core`, `pack_lang`), and batch mode groups units by language so each call carries
   one language pack. `--teach` is replaced by these genes. `runs.json` records each pack by name
   and hash.
5. **KPIs** (`collect.py`): the quality filter is all six units passing; source tokens ported per
   LLM token, length and cost per 1,000 source tokens, reported per language and combined. The
   chart gains a language filter.
6. **First generation**: six to eight genomes on the cheap models that passed when taught
   (Haiku 5.5, DeepSeek v4.1 flash, MiniMax M3.1 flash, Tencent hy4, MiMo v2.6 flash) with packs
   on and off, plus one Sonnet 5.5 reference; $0.10 cap per genome, about $0.30 in total.

## Left to the builder

The packs' exact wording, the C++ example, and how the chart's language filter looks.
