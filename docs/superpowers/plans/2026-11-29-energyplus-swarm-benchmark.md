# EnergyPlus Swarm Benchmark Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A benchmark that ports three EnergyPlus modules chunk by chunk in parallel, glues them,
judges every function, and becomes the objective of the evolve search.

**Architecture:** Per slice, a recorder wraps every C++ function with clang and logs its calls as
cases; a generator writes the Mojo contract; a judge scores each function isolated (callees
replaced by replay stubs) and glued. `swarm.py` runs a genome over a slice; `search.py` gets a
swarm mode. Milestone 1 (Tasks 1-4) ends with hand-written reference ports passing 100% and costs
no API money.

**Tech Stack:** Python 3 (WSL), libclang 18.1.1 via `uv run --no-project --with libclang==18.1.1`,
g++ 13, Mojo 1.2 via pixi, EmberJson 0.5.0, Optuna 5.1.

**Spec:** `docs/superpowers/specs/2026-11-29-energyplus-swarm-benchmark-design.md`

## Global Constraints

- Code in the WSL clone `~/github/mojo-anything/evolve/`; run with PATH from `~/bin/ma`
  (pixi, cargo, `~/.local/bin` for uv). Launch scripts from PowerShell, not Git Bash.
- Record with `g++ -std=c++17 -O1 -ffp-contract=off`; build Mojo with `--fp-mode contract=off --Werror`.
- Floats cross as JSON through EmberJson's writer; NaN, the infinities and -0 as `$num` markers.
- Models: temperature 0, seed 0, temperature-capable only. Output cap per call 2x chunk source tokens + 64.
- No paid call without the owner's confirmation of the spend. Never type the OpenRouter key.
- Train slices `extended_hi`, `csv_parser`; test slice `idf_parser`.
- No commits unless the owner asks.

## Review Focus

- A function whose recorded cases never reach a branch: the reference passes, a wrong port passes too. Every function needs at least 3 cases, and a stub that raises must fail them (Task 4).
- Out-parameters and member state: a port that returns the right value but leaves a reference argument or `self` field wrong must fail (Task 1 records `args_after` and `self_after`; Task 3 compares them).
- Float formatting: `%.17g` against Mojo's shortest form must compare as numbers, NaN and -0 included (Task 3 reuses `eval_cpp.py`'s numeric comparison).
- A glued build failing on one chunk must not zero the whole module: only chunks named in errors are swapped for stubs (Task 3 test `one_bad_chunk_costs_one_function`).
- Chunk files from a reply with extra top-level code (imports, a second definition) must not break the glue: duplicates of contract names are dropped (Task 5).

---

### Task 1: Recorder

**Files:**
- Create: `evolve/swarm/record.py`, `evolve/swarm/slices/<slice>/slice.json` (×3), `evolve/swarm/slices/<slice>/inputs.cpp` (×3)
- Test: `evolve/swarm/test_record.py`

**Interfaces:**
- Produces: `slice.json` = `{name, sources: [EnergyPlus paths], functions: [qualified names], entry: [qualified names], schema?: path}`; `cases/<fn>.jsonl`, one line per call: `{"caller": str|null, "args": [...], "self": {...}|null, "args_after": [...], "self_after": {...}|null, "state": {...}, "state_after": {...}, "out": value|null, "raised": str|null}`.

- [ ] Write `test_record.py`: after `record.py extended_hi`, every function in `slice.json` has ≥3 cases; `heatindex` cases carry `state`; `SolveRoot` cases carry `caller`; re-running is byte-identical.
- [ ] Run it; expect FAIL (no recorder).
- [ ] Implement `record.py <slice>`: copy sources from `~/github/EnergyPlus` (fork a772faae4) into a scratch dir, insert a logging guard at each function's body start and each return with libclang (byte offsets), compile with `inputs.cpp` (unit-test inputs from `tst/EnergyPlus/unit/{ExtendedHI,CsvParser,IdfParser}.unit.cc` plus generated ones), run, split the log into `cases/`. Calls a function makes to itself inside one top call are recorded too. IdfParser uses the trimmed schema (spec).
- [ ] Run it on all three slices; expect PASS and case counts printed per function.

### Task 2: Contract and chunks

**Files:**
- Create: `evolve/swarm/contract.py`
- Output: `slices/<slice>/contract.mojo`, `slices/<slice>/chunks.json`
- Test: `evolve/swarm/test_contract.py`

**Interfaces:**
- Produces: `chunks.json` = `[{id, kind: "function"|"type", name, mojo_name, cpp, signature, callees: [ids], callers: [ids], summary}]`; `contract.mojo` holds every type in full and every function as a signature with body `raise Error("not ported: <name>")`.
- [ ] Test: `contract.mojo` builds with `mojo build --Werror`; every `functions` entry from Task 1 has one chunk; `mojo_name`s are unique; `SolveRoot` takes a Mojo function-type parameter.
- [ ] Implement from `chunks/energyplus.json` plus libclang declarations; types map as in `api_run`'s units (`std::string`→`String`, `std::vector<T>`→`List[T]`, `double`→`Float64`, `int`→`Int32`...); a class's methods become methods of its struct.
- [ ] Run; expect PASS for all three slices.

### Task 3: Judge

**Files:**
- Create: `evolve/swarm/judge.py`
- Test: `evolve/swarm/test_judge.py`

**Interfaces:**
- Consumes: `cases/`, `chunks.json`, `contract.mojo`.
- Produces: `judge(slice, chunk_files: dict[id, str]) -> {"isolated": {fn: [passed, total]}, "glued": {fn: [passed, total]}, "swapped": [ids], "build_errors": {id: str}, "entry": [passed, total]}`.
- [ ] Test `one_bad_chunk_costs_one_function`: reference chunks with one replaced by a syntax error → glued build succeeds after one swap, only that function fails.
- [ ] Implement: a generated Mojo driver per function reads its cases (EmberJson), calls it, prints result, `args_after` and `self_after`; Python compares with `eval_cpp.py`'s numeric rule. Isolated: the chunk plus replay stubs (generated Mojo returning the recorded `out` for matching `args`) for its callees. Glued: all chunks; on build failure swap chunks named in the errors for replay stubs and retry, at most once per chunk.
- [ ] Run; expect PASS.

### Task 4: Reference ports (milestone 1)

**Files:**
- Create: `slices/<slice>/ref/<id>.mojo` for every chunk (~57)
- Test: `evolve/swarm/test_reference.py`

- [ ] Test: for each slice, `judge` on `ref/` gives 100% isolated and glued and 100% entry; each ref chunk alone builds against the contract; replacing any one function with its contract stub fails that function's cases.
- [ ] Write the ports by hand (no API calls), following the C++ statement order.
- [ ] Run; expect PASS. Update `docs/STATUS.md` only if this lands in the repo; report case counts and pass rates to the owner. **Milestone 1 ends here.**

### Task 5: Swarm runner

**Files:**
- Create: `evolve/swarm/swarm.py`
- Test: `evolve/swarm/test_swarm.py` (fake model returning ref chunks, as `test_rename.py` does)

**Interfaces:**
- Consumes: `api_run.call`, `api_run.system_for`, `judge`.
- Produces: `swarm.py <gen> <id> --slice S [genes]` writes `swarm-gen<gen>/<id>/individual.json` with `genome` (model, effort, pack_core, pack_lang, cpp_pack, short, sort, rename, context, contract_style, repair, final_agent), `rounds: [{calls, usage, cost_usd, isolated, glued, failing}]`, `kpis` (glued share, usd per 1k correct tokens, efficiency, failures by cause).
- [ ] Tests: all chunks sent concurrently (fake records overlap); `--context contract+callees` puts callee C++ in prompts; a fake that breaks one chunk gets it repaired in round 2; `--rename` uses one map for contract and chunks and round-trips to 100%; a reply holding a duplicate contract definition is cleaned.
- [ ] Implement: threads, one call per chunk; repair rounds send failing chunks with their errors and their callees' errors; final agent gets the glued module and remaining failures; budget stop as `api_run`.
- [ ] Run; expect PASS (no API spend).

### Task 6: Search in swarm mode

**Files:**
- Modify: `evolve/search.py`, `evolve/holdout.py`
- Test: `evolve/test_search.py` (new checks)

- [ ] Tests: `--swarm` suggests the new genes; history rebuilds only from `swarm-gen*`; objectives are [glued share max, usd/1k min, efficiency max]; a setup without a 26-unit score below 50% is not sent to the swarm; `holdout.py --swarm` scores a front on `idf_parser` only.
- [ ] Implement.
- [ ] Run `test_search.py`; expect all checks PASS.
- [ ] Ask the owner to confirm the first paid generation (estimate printed by `search.py --swarm --dry-run`).
