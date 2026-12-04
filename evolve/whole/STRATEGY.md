# Whole-EnergyPlus to pure Mojo: working strategy

Owner's goal (2026-11-30): transpile the entire EnergyPlus repository to pure Mojo, bit-exact, with
this machine and $150 of OpenRouter, full freedom of method. Scope, purity and "done" are in the
memory note `energyplus-mojo-transpile-goal` and in
`docs/superpowers/specs/2026-11-30-swarm-harness-week-design.md` (scope sections only; its week
plan is not binding).

## What earlier work teaches (EnergyPlusMojo survey, 2026-11-30)

- A faithful 1:1 port written file by file ended at ~12,428 compile errors with a broken
  `EnergyPlusData` keystone and was pruned. Lesson: the skeleton (every type, every signature,
  the state struct) must compile before any body is written, and must keep compiling.
- Per-function oracles (verbatim upstream compiled by g++, exact comparison) worked; they refused
  functions taking `EnergyPlusData` (82 of 189). Lesson: the oracle must carry state.
- Mojo pitfalls: FMA contraction (we build with `--fp-mode contract=off`), libm differs from glibc
  (we translate glibc 2.39's libm), g++ folds `pow(x,2)` to `x*x`, ObjexxFCL vs std min/max on NaN,
  -0 in abs, float returns, x87 long double, strings.

## Measurements (2026-11-30)

- 7,235 functions in the chunk index; 3,423 touch no state field but hold only 8% of the code.
- Call graph: 52 waves; only 5 strongly connected components larger than one (largest 28, VRF).
- C++ features without a direct Mojo form (regex counts in src/EnergyPlus): 504 derived classes,
  1,490 `override`, 295 `dynamic_cast`, ~4,640 raw pointers, 111 `goto`, 408 capturing lambdas,
  91 templates, 142 `throw`.
- Mojo 1.2 probe: trait + `Variant` dispatch expresses virtual calls over a closed set of derived
  types; `Pointer(to=...)` expresses raw pointers into state. No classes, no inheritance, no goto.

## The book, measured (build-full, every option on, 2026-11-30)

EnergyPlus fork at a772faae (2026-11-24). 72 link steps: energyplus, libenergyplusapi,
energyplus_tests, ~60 Fortran programs (Transition-*, ExpandObjects, Basement, Slab, ...), parser,
the C API test programs. Linked translation units: 933, 1,827,579 lines (.cc 1.32M, .c 263k,
.f90 153k, .cpp 95k), before repository headers. Largest parts: src/EnergyPlus 712k, tst 484k,
SQLite 239k, generated sources in the build 120k (embedded epJSON schema), Transition 68k,
ExpandObjects 34k, Windows-CalcEngine 25k, ssc 23k, Basement 22k, re2 21k, DElight 17k, Slab 15k.
ObjexxFCL and eigen are mostly headers. Linked shared system libraries: libc, libm, libmvec,
libstdc++, libgcc_s, libpython3.12. Tools: `linkmap.py`, `linked_members.py`, `book_size.py`.

## Plan of attack

1. **Link map** from a build with every option on (`build-full`, `-Wl,--trace`): the exact list of
   translation units and archive members that the programs link.
2. **Type model**: libclang over `compile_commands.json`, every record, field, base, enum, typedef,
   global and function declaration, deduplicated across translation units by USR.
3. **Skeleton emitter** (deterministic, no LLM): the whole program as Mojo types and stub
   functions, compiling. Mapping rules are mechanical and recorded: base class -> trait plus
   flattened fields in each derived struct; polymorphic holders -> `Variant` over the closed set of
   derived types; raw pointer -> `Pointer`; ObjexxFCL arrays -> the translated ObjexxFCL module.
   A mechanical mapping of a C++ entity is not "new structure".
4. **Oracle from the same model**: generated C++ encoders and Mojo decoders for every type, so a
   function's recorded state (its `state_fields`) loads into the Mojo skeleton. Recording samples
   calls from the example files and unit tests.
5. **Swarm fills bodies** in call-graph waves against the always-compiling skeleton; a body that
   breaks the build is rejected alone; each body is checked against its recorded cases.
6. **Whole-program checks** once stitched: example-file outputs byte for byte, the translated
   unit tests, and a lockstep trace diff to find the first diverging function.

## Progress

- 2026-11-30: type model (`typemodel.py`): 305 EnergyPlus units, 0 parse errors, 580 s on 8 jobs;
  8,536 records, 1,048 enums, 1,679 globals, 29,634 functions (with included third-party headers).
- 2026-11-30: skeleton v0 (`skeleton.py --build`) type-checks with 0 errors: 572 enums, 1,312
  structs, 3,517 free functions plus methods, ~103k lines. `mojo build` elaborates only what main
  reaches (an injected error passed); `mojo package` checks every declaration (8,723 errors on the
  first emission), so the check is `mojo package`. Fixes on the way: names that shadow Mojo
  built-ins (`Error`) get `_`; template specialisations skipped; placeholder params default to
  NoneType; unique_ptr -> Optional[OwnedPointer[T]] (breaks by-value cycles), shared_ptr ->
  Optional[ArcPointer[T]]; a record holding a move-only field is Movable only (as in C++).
- v0 shortcuts still open: 120 placeholders (ObjexxFCL, std::map/set/function, third party),
  templates, non-default constructors, operators, default arguments, polymorphic dispatch
  (inheritance is flattened only), overloads differing only by const-ness, reference returns.
- Glossary agents started 2026-11-30: glibc 2.39 libm -> `glossary/libm`, ObjexxFCL -> `glossary/objexx`.

## Spend log

| Date | What | USD |
|---|---|---|
| 2026-11-30 | swarm gens 1-3 (before the $150) | 0.639 |
| 2026-11-30 | fill smoke (5 fns, DeepSeek v4.1 Flash) | 0.0028 |
| 2026-11-30 | fill pilot60 (60 fns + 1 repair): 46/60 compile | 0.0293 |
| 2026-11-30 | fill pilot60b (new rules, skeleton v1): 54/60 compile | 0.0343 |
| | **total of the $150** | **0.0664** |

| 2026-11-30 | libfill: EPVector (not accepted, 17 errors left) | 0.0207 |
| 2026-11-30 | libfill --fix: ObjexxFCL Array1D/2D/3D package errors (accepted, tests pass) | 0.0259 |
| 2026-11-30 | context A/B, 2 x 150 functions | 0.1169 |
| 2026-11-30 | fill wave1 (986 placeholder-free functions, 2 repairs): 893 compile (806 first try) | 0.3899 |

Wave 1 prompts (measured): mean 2,044 prompt tokens (863 cached, the rules) and 161 completion tokens
per call. Of the user part, 78% is skeleton context (declarations), 18% the C++, 3% the target
declaration; C++ comments are 4% of the prompt. Names are sent as they are, not anonymised.
After wave 1 the skeleton was rebuilt with the real ObjexxFCL types (move-only records get an aborting
copy constructor, probe/nocopy.mojo): 0 errors, and all 893 stored bodies still compile.
Context A/B (2026-11-30, the same 150 new functions, seed 7, DeepSeek v4.1 Flash, 1 repair, not stored):
full context 127 first try / 136 final for $0.0724 (2,577 prompt tokens per call); trimmed context
(members the C++ names only) 124 / 140 for $0.0445 (1,711). Trim is the default: 39% cheaper, final rate
no worse. Offline over 4,555 functions the trimmed context is 79% smaller (max 90k -> 6.7k chars).
Replay codec (replaygen.py): 2,684 types, 30,560 of 32,607 fields carried, builds with 0 errors.

| 2026-11-30 | libfill: EPVector retry with idioms (not accepted, 15 errors) | 0.0247 |
| 2026-11-30 | wave2 first start, stopped mid round 0 (rules lacked ObjexxFCL 1-based indexing) | ~0.1-0.2, unlogged |

| 2026-11-30 | fill wave2 (1,130 functions, trimmed context, ObjexxFCL rules, lint): 1,040 compile (975 first try); store 1,933 | 0.3802 (balance delta 0.3803) |
| 2026-11-30 | base3: DeepSeek v4.1 Flash on the fixed 150-function set under the fixed gate (trim, 1 repair): 96 first try, 116 final | 0.0560 (balance 50.8965 -> 50.8412) |

Wave 2's and the context A/B's compile figures predate two gate fixes (`fill.check` lacked `objexx/`; the pass loop was capped at 6 and accepted leftovers), so they overstate. base3 is the first baseline under the fixed gate: 64% first try, 77% after one repair, $0.00048 per compiling function.

| 2026-11-30 | ab4-anon: the same 150, anonymised (otherwise as base3): 84 first try, 111 final | 0.0484 (balance 50.8405 -> 50.7921) |

Anon vs plain under the fixed gate: 14% cheaper (completion tokens -23%, prompt -7%), 5 fewer compile (4 anon-only, 9 plain-only); per compiling function 0.436 vs 0.482 m$. Anonymisation is not a free win on compile rate: names carry meaning the model uses.
| 2026-11-30 | ab4-full: the same 150, full context: 94 first try, 114 final (2,835 prompt tokens per call vs 1,922 trimmed) | 0.0833 (balance 50.7921 -> 50.7088) |

Trim vs full under the fixed gate: trim 116 for $0.0560, full 114 for $0.0833. Trim stays the default (33% cheaper, no worse). The arms disagree on 18 functions (8 full-only, 10 trim-only): a retry with the other context is a cheap repair route to test.
Local models (no spend): gemma4 12B 54/150, qwen3.5 4B 46/150, all inside DeepSeek's 116. Elab3: 8 bodies dropped (List iteration over move-only elements, even `for ref`); idioms.md corrected; store 1,705.

Measured account balance (balance.py, GET /api/v1/credits), 2026-11-30 before wave2's restart:
$507 credited in the account's lifetime, $455.22 used, **$51.78 left**. That balance, not the $150 + $50
figure, is the binding limit. Each run is now bracketed by balance readings (`.build/<run>.balance`).

Bug found by reading a prompt (2026-11-30): the reply to F4616 compiled but wrote `OutAirUnit[i - 1]` for
C++ `OutAirUnit(i)` -- ObjexxFCL arrays keep base 1. Fixes: the rule is in RULES; `fill.lint` rejects an
index shifted by `- 1` that the C++ does not shift (`len(v) - 1` for back() allowed); the trimmed context
shows the structs of shown fields one level down (OAUnitData.Name was missing). Compile-only acceptance
cannot catch this class; the replay against recorded cases must.

2026-11-30: the owner added $50 to OpenRouter (budget now $200), and ruled that Claude builds the
harness and calls OpenRouter but does not translate code itself (memory `transpile-via-openrouter-only`).

Claude usage (this session and its subagents, from the transcripts' `usage` fields, one count per API
response; the Ultra plan carries it, so these are API-equivalent prices, not charges), 2026-11-30:

| Who | Model | Calls | Cache write | Cache read | Output | API-equivalent USD |
|---|---|---:|---:|---:|---:|---:|
| main session | Opus 5.5 | 1,336 | 4.40M | 372.5M | 1.25M | 134.65 |
| subagents | Opus 5.5 | 430 | 2.56M | 79.6M | 0.54M | 47.24 |
| subagents | Sonnet 5.5 / Haiku 5.5 | 10 | 0.22M | 0.19M | 0.03M | 0.34 |
| | | **1,776** | **7.17M** | **452.2M** | **1.82M** | **~182** |

Prices: Opus 5.5 $4 in / $20 out / $0.20 cache read, cache writes at the 1-hour rate (2x input). At
the 5-minute rate (1.25x) the total would be ~$161. Cache reads are 40% of the cost, output 20%.
Plan meter: 6% of the weekly all-models limit used. Agents still running add to this.

Glossary: libm done 2026-11-30 (agent): 33 glibc 2.39 functions, pure Mojo, 0 mismatches on
4,484,989,554 inputs (FMA/AVX2 ifunc variants; negative control 7.08M mismatches);
`glossary/libm/`.

## Replay against recorded cases (2026-11-30, evening)

Recorder rebuilt with the memory cap (before-parts over 256 KB to temp files, 16 GB address space per
recording) and rerun on the quiet VM: 4 inputs, every eplus output byte-identical to the plain build,
recordings deterministic, MemAvailable never moved off ~31 GB. 41,346 records (7,012 too_big, was
8,886), 2,146 functions with cases, 13.9 GB, recording 4.5-12 min per pass.

Of the 1,705 stored bodies, 641 have cases, and 354 of those are `pass` (empty C++ bodies): the first
20 by id were all such, so `--limit 20` passed 20/20 and proved nothing. Sample of 60 bodies with a
flippable operator (seed 0): 52 replayed, **34 pass, 9 fail, 9 crash**. Of the 9 fails, 6 are a callee
not filled yet (`not ported: F...`); 3 are wrong answers that compiled (F4304, F4715, F5353).
Mutation control (one type-preserving flip per replayed body: comparisons, ==, booleans): of the 34
that pass, 20 mutants are caught, 14 survive; F689's survivor is equivalent on the recorded inputs
(ratio 1, so `x / 1 == x`), i.e. the survivors measure input coverage, not a blind comparison.
Replay driver fixes: every module struct allocated as EnergyPlusData's C++ constructor does (empty
Optionals crashed 8 bodies that read `state.dataFluid` etc.), and a 1 GB stack for it.
