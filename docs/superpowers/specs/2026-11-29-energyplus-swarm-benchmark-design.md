# EnergyPlus swarm benchmark (design)

Approved by the owner on 2026-11-29. Code lives in the WSL clone `~/github/mojo-anything/evolve/`.

## Intent

The owner's end goal is a pure-Mojo EnergyPlus with no C++ glue, ported by a swarm: the code
base is cut into small chunks, every chunk goes to its own small agent at the same moment, the
outputs are glued mechanically, failures go to shrinking repair swarms, and one large-context
agent fixes what is left. This benchmark tests whether that pipeline can work, on real connected
EnergyPlus code, and becomes the objective the harness search (`evolve/search.py`) optimises in
place of the 26 small units.

Questions it must answer:

- Do chunks ported without seeing each other's output fit together once glued?
- Does the failure count shrink round by round, and does it reach zero or stall?
- What does each round cost, and what does that project to per 1k lines (and 1M lines)?
- Where does it break: interfaces, types, state, deep call chains, or logic?

## Goals

- A repeatable benchmark on three standalone EnergyPlus modules, with every function a chunk,
  leaf or not, all sent in parallel.
- Recorded cases for every function (not only entry points), from the original C++.
- A swarm runner whose configuration is a genome the Optuna search can tune.
- Search on two modules, hold the third out.

## Non-goals

- The whole of EnergyPlus, shared state at scale (`EnergyPlusData`), or a full EnergyPlus build.
- Functions over 8k tokens (no chunk in these modules is over 8k, so no part glueing).
- Any C++ in the result: the glued module is pure Mojo.

## Anti-goals

- A benchmark that passes because a judge checks less than it seems (an unported stub matching a
  throwing case, a function never called by its cases, empty recordings). Every function must have
  cases that reach it, and a stub must fail.
- Numbers not measured, or measured on a setup other than the one claimed.

## Constraints

- Only models that accept temperature, at temperature 0 and seed 0 (memory rule).
- $5 total budget, about $3.10 left on 2026-11-29; confirm before every paid run.
- Never type the OpenRouter key; it is read from `~/.config/openrouter/key`.
- Record with `-O1 -ffp-contract=off` and build Mojo with `--fp-mode contract=off` (pitfalls).
- Output cap per call: 2x the chunk's source tokens + 64, as in the current search.

## Slices

From the clang chunk index (`evolve/chunks/energyplus.json`), EnergyPlus fork at a772faae4:

| Module | Lines | Functions (non-leaf) | Depth | Tokens | Calls out | Role |
|---|---|---|---|---|---|---|
| ExtendedHeatIndex.cc | 561 | 14 (8) + `General::SolveRoot` | 5 | 6.0k | 1 | train |
| InputProcessing/CsvParser.cc | 447 | 17 (10) | 7 | 3.2k | 0 | train |
| InputProcessing/IdfParser.cc | 820 | 23 (16) | 8 | 7.5k | 2 | test (held out) |

`SolveRoot` is ported with ExtendedHeatIndex as one more chunk. IdfParser builds nlohmann JSON;
its Mojo side uses EmberJson.

## Approaches considered

- **Full EnergyPlus build with tracing** at function boundaries: real inputs, but an hour-plus
  build and state capture across the whole program. Not needed once the slices are standalone.
- **Compile only the module, record every function** (chosen): the module's own `.cc` with g++,
  each function wrapped to log its arguments and result, driven by the module's unit-test inputs
  plus generated ones. Cheap, and non-leaf functions get cases too.
- **Leaf functions only**: rejected by the owner; in a full swarm a function whose callees are
  being written at the same moment is the normal case.

## How it works

1. **Oracle.** A clang rewrite wraps every function of the module so that a call logs its
   arguments, the state it reads and writes, and its result (or exception) as one JSON line.
   The module is compiled with g++ and driven by its unit tests' inputs plus generated inputs.
   Each function's recorded calls are its cases.
2. **Contract.** Before the swarm, the Mojo signature of every function and type in the module is
   generated mechanically from the C++ declarations. Every agent gets its own chunk plus this
   contract, so names and types agree without agents waiting for each other.
3. **Swarm.** `evolve/swarm.py` sends every chunk at once, one call each, and writes each reply
   as a chunk file.
4. **Glue.** The chunk files are joined into one `module.mojo` (types first) and built.
5. **Judge.** Every function is tested on its own cases inside the glued module; the entry points
   are also run end to end. A build failure is attributed to the chunks the errors name.
6. **Repair.** Up to two rounds send only failing chunks with their errors (and the errors of the
   functions they call). An optional final round gives one large-context agent the whole glued
   module and the remaining failures.

## Genes

From today's search: model, effort, core pack, language pack (and its version), short rules,
provider routing, rename.

New:

- `context`: what each agent sees: `contract`, `contract+callees` (callees' C++), or
  `contract+callees+callers`.
- `contract_style`: Mojo signatures only, or with each function's one-line C++ summary.
- `repair`: 0, 1 or 2 swarm repair rounds.
- `final_agent`: off or on.

## Objectives

1. Functions passing after glue and all repair, maximised (replaces "% cases passed").
2. USD per 1k correct Mojo tokens, minimised, from the whole bill of every round.
3. Efficiency: correct Mojo tokens over output tokens, maximised.

Recorded, not optimised: failures left after each round, wall time, end-to-end pass, failures by
cause (interface, type, state, logic).

## Search

- Each generation is 10 setups in parallel, as now; history is filtered to swarm runs.
- Train: ExtendedHeatIndex and CsvParser. IdfParser is scored only on a generation's front, as
  `holdout.py` does today.
- The 26 small units stay as a cheap first check (owner did not object; Claude's call): a setup
  that fails them is not run on the swarm.
- About $0.03-0.10 per setup, so $0.30-1.00 per generation.

## Calls made after the builder check (Claude's, owner may overrule)

- **Judging a non-leaf function.** Two scores. *Isolated*: the chunk is built alone against the
  contract, with every callee replaced by a generated Mojo replay stub that returns the recorded
  result for the recorded arguments, so a function is judged on its own logic. *Glued*: the real
  callees. If the glued module does not build, each chunk named in the errors is swapped for its
  replay stub until it builds, and the swapped chunks count as failed. Objective 1 is the glued
  share; the isolated share is recorded, and the gap between the two measures cascade failures.
  Replay stubs are test scaffolding in Mojo, never part of a result.
- **IdfParser's schema.** A trimmed schema: the checked-in `Energy+.schema.epJSON` restricted to
  the object types the cases use. Functions that only the unit-test fixture defines are not in the
  module.
- **Rename with a contract.** One placeholder map for the whole module, applied to the contract
  and to every chunk, so names still agree across agents.
- **SolveRoot.** Its parameter is a Mojo function type in the contract. It is judged through its
  ExtendedHeatIndex callers: its cases are the recorded calls, keyed by caller, and its replay stub
  serves those callers' isolated runs.
- **Pre-check on the 26 units.** A setup already scored on them reuses that score. A new one must
  pass at least half the cases before it reaches the swarm.

## Owner's answers to the builder check (2026-11-29)

- **Reference ports: yes.** Claude hand-writes a reference Mojo port of all three modules, at no
  API cost, before any paid run. Each must pass 100% of its recorded cases, isolated and glued, and
  each function's chunk must compile against the contract on its own: this proves the oracle, the
  contract and the judge. An unported stub for any function must fail its cases.
- **Budget:** not answered; planned as two or three generations at $0.30-1.00 each, with about
  $0.50 kept for held-out IdfParser runs. Every paid run is still confirmed first.

## Left to the builder

- The rewrite that wraps functions for recording, and how state reads are captured (for
  ExtendedHeatIndex, the two state fields `heatindex` touches).
- The C++ to Mojo type mapping for the contract, and how classes, enums and templates appear in it.
- Input generation for each module beyond the unit tests.
- How build errors are mapped to chunks.
