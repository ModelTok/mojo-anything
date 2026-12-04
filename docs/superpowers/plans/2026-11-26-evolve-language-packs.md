# Evolve language packs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Judge every genome on 3 Rust and 3 C++ units, with switchable Mojo-core and per-language knowledge packs, then run generation 6 and measure source code ported per token and per dollar.

**Architecture:** Everything lives in `evolve/` of the WSL clone `~/github/mojo-anything`. A C++ judge joins the two Rust judges; `api_run.py` assembles its system prompt from packs per language group; `collect.py` reports per-language KPIs into `runs.json`, which the chart reads.

**Tech Stack:** Python 3 (stdlib only), Mojo 1.2 through `pixi run --manifest-path pixi.toml mojo`, g++ 13 in WSL, OpenRouter.

**Spec:** `docs/superpowers/specs/2026-11-26-evolve-language-packs-design.md`

## Global Constraints

- Mojo 1.2, every build with `--Werror`; run commands through `~/bin/ma '<cmd>'` in WSL.
- The transpilers repo (`/mnt/c/Github/ModelTok/transpilers`) is read only: copy from it, never write to it.
- Expected C++ output comes from running the original C++ with g++, never from a Mojo 1.0 reference.
- Every pack example builds with `--Werror` before any run uses it.
- Budget: `--budget-usd 0.10` per genome; generation 6 stays under about $0.30. Spent so far: about $0.18 of $5.
- No commits unless the user asks; `evolve/` is uncommitted.
- Tokens are characters / 3.5 after removing comments and blank lines, for Rust and C++ alike.

## Review Focus

- A candidate that prints nothing or crashes: the judge must report 0 passed with the error, not a Python traceback (Task 1 test 3).
- A unit missing from a batch reply in one language group must not hide the other group's results (Task 3 test 2).
- A genome with both packs off must still send the base Mojo rules, so "no packs" means "rules only", as gen 4 had (Task 3 test 1).
- Floats in C++ driver output (`Triangle` areas) must compare as printed text from both sides; a mismatch in the last digit is a real failure, not noise (Task 1 test 1, reference passes exactly).
- Runs recorded before this change (gens 0–5, Rust only) must still load and show in the chart (Task 4 test 2).

---

### Task 1: C++ units and judge

**Files:**
- Create: `evolve/cpp_units/<name>/{unit.cpp, driver.cpp, ref.mojo, driver.mojo}` for `levenshtein`, `Triangle`, `parse_positive`
- Create: `evolve/eval_cpp.py`
- Test: `evolve/test_eval_cpp.sh`

**Interfaces:**
- Produces: `python3 evolve/eval_cpp.py <name> <candidate.mojo> [agent_tokens]` printing one JSON line with the keys eval2.py prints: `compiles`, `passed`, `total`, `build_error`, `code_tokens`. A case is one line of the C++ driver's output; `passed` counts lines equal at the same position.

- [ ] **Step 1:** Copy `cpp_unit`, `cpp_driver`, `mojo_unit`, `mojo_driver` of the three tasks from `/mnt/c/Github/ModelTok/transpilers/data/sft/benchmark/frozen_diverse.jsonl` into the four files per unit. Port `ref.mojo` and `driver.mojo` to Mojo 1.2 (`def`, no `let`/`fn`, `raises` where they throw; the driver imports the unit as `from unit import ...`).
- [ ] **Step 2:** Write `test_eval_cpp.sh`: (1) each `ref.mojo` gives `passed == total > 0`; (2) a stub file defining the exports with wrong bodies gives `compiles: true, passed < total`; (3) an empty file gives `compiles: false` with a non-empty `build_error`.
- [ ] **Step 3:** Run it. Expected: fails, `eval_cpp.py` does not exist.
- [ ] **Step 4:** Implement `eval_cpp.py`: g++ `-O1 -ffp-contract=off` builds `unit.cpp` + `driver.cpp` in a temp dir and caches the output in `cpp_units/<name>/expected.txt`; the candidate is copied as `unit.mojo` next to `driver.mojo` and built with `--Werror`; build errors are reported as `error:` lines, as eval2.py does.
- [ ] **Step 5:** Run `bash evolve/test_eval_cpp.sh`. Expected: all three checks pass for all three units.

### Task 2: Knowledge packs

**Files:**
- Create: `evolve/knowledge/mojo-core.md`, `evolve/knowledge/from-rust.md`, `evolve/knowledge/from-cpp.md`, `evolve/check_knowledge.py`
- Remove after Task 3 uses the packs: `evolve/teach.md`

**Interfaces:**
- Produces: packs as Markdown; a pack's Mojo example sits between the lines `Mojo 1.2:` and the end of the file, with its source example above it. `python3 evolve/check_knowledge.py` exits 0 when every pack example builds with `--Werror`.

- [ ] **Step 1:** Split `teach.md`: the facts go to `mojo-core.md`; the Rust example and Rust mappings (Option, Result and `?`, `&str`, Vec, HashMap, `match`, integer types, `format!`) go to `from-rust.md`.
- [ ] **Step 2:** Write `from-cpp.md`: mappings for constructors to `def __init__(out self, ...)`, methods to `mut self`, `throw` to `raise Error(...)` with `raises`, `std::vector` to List, `std::map` to Dict, `T&` to `mut`, operator overloads to dunders, templates to parameters, `size_t`/`int` to Int; one example (a small class with a method that throws) that is none of the three benchmark units.
- [ ] **Step 3:** Run `python3 evolve/check_knowledge.py`. Expected: fails until the script exists, then exit 0 with one `ok <pack>` line per pack that has an example.

### Task 3: Runner assembles packs per language

**Files:**
- Modify: `evolve/units.json` (add `"lang"` to every unit; three C++ units with `"source"`, `"exports"`, `"judge": ["evolve/eval_cpp.py", "<name>"]`); rename the `"rust"` key to `"source"` for the Rust units
- Modify: `evolve/api_run.py`
- Test: `evolve/test_api_run.sh`

**Interfaces:**
- Consumes: packs (Task 2), `eval_cpp.py` (Task 1).
- Produces: flags `--pack-core` and `--pack-lang` (store_true; `--teach` becomes both); `--units` default is all six. The genome records `pack_core`, `pack_lang` and `packs: [{name, sha256}]`; each run records its `lang`; `results` is keyed by unit as before.

- [ ] **Step 1:** Write `test_api_run.sh` with `--dry-run` checks: (1) no packs: the printed system prompt size equals today's base rules; (2) batch mode with both packs prints two groups, `rust` with `from-rust` and `cpp` with `from-cpp`, never both packs in one group; (3) `--units codegen_py` prints one group with no C++ pack.
- [ ] **Step 2:** Run it. Expected: fails on unknown flags.
- [ ] **Step 3:** Implement: `source_code(u)` replaces `rust_source(u)` (same comment stripping for `//`, `/* */`); `briefs()` groups units by `lang`; `system_for(lang, core, lang_pack) -> str` builds the prompt; the dry run prints group, packs and estimated tokens; the brief says "Port this <Rust|C++>".
- [ ] **Step 4:** Run `bash evolve/test_api_run.sh`. Expected: pass. Then one real call on the cheapest model to prove the path end to end: `python3 evolve/api_run.py 6 smoke --model deepseek/deepseek-v4.1-flash --effort none --units levenshtein --pack-core --pack-lang --budget-usd 0.01`; expected a result line with `levenshtein` judged (any score) and cost under $0.001.

### Task 4: Per-language KPIs

**Files:**
- Modify: `evolve/collect.py`, the chart page `index.html` in the scratchpad `evolve-3d/` folder

**Interfaces:**
- Consumes: runs with `lang` per run and unit (Task 3).
- Produces: in each individual's `kpis`: `by_lang: {rust|cpp: {source_tokens, passed, total, quality_pass}}`; `source_tokens` (sum); `efficiency_rust_ported_pct` keeps its name for older runs and `efficiency_source_ported_pct` is added for all; `usd_per_1k_source_tokens` beside `usd_per_1k_rust_tokens`.

- [ ] **Step 1:** Implement in `collect.py`; language comes from `units.json`, and runs without `lang` are Rust.
- [ ] **Step 2:** Run `python3 evolve/collect.py` and check: gen 5 `C5` still has `quality_pass: true` and its old KPIs unchanged; `smoke` from Task 3 has a `cpp` entry in `by_lang`.
- [ ] **Step 3:** Chart: add a Lang column (`rust`, `cpp` or `rust+cpp`) to the table and the per-language cases to the detail panel; republish the artifact.

### Task 5: Generation 6

**Files:**
- Create: `evolve/gen6/` (written by the runner), `evolve/gen6/RESULTS.md`

- [ ] **Step 1:** Run these genomes, all `--mode batch --repair 2 --max-tokens 8000 --budget-usd 0.10`, units all six:

| ID | Model | Effort | Packs |
|---|---|---|---|
| A1 | anthropic/claude-haiku-5.5 | none | core + lang |
| A2 | anthropic/claude-haiku-5.5 | none | core only |
| A3 | anthropic/claude-haiku-5.5 | none | none (base rules) |
| A4 | deepseek/deepseek-v4.1-flash | none | core + lang |
| A5 | minimax/minimax-m3.1-flash | low | core + lang |
| A6 | tencent/hy4 | none | core + lang |
| A7 | xiaomi/mimo-v2.6-flash | default, `--max-tokens 16000` | core + lang |
| A8 | anthropic/claude-sonnet-5.5 | low | core + lang |

  Stop if the generation's total passes $0.30.
- [ ] **Step 2:** `python3 evolve/collect.py`; copy `runs.json` to the chart folder and republish.
- [ ] **Step 3:** Write `gen6/RESULTS.md`: one row per genome (cases per language, tokens, cost, source tokens ported per token, USD per 1k source tokens), what packs changed (A1 vs A2 vs A3), and the next generation's proposal.
