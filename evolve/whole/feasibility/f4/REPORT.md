# F4/F5: typed AST clone classes (2026-11-30)

Measured with `f4_keys.py` (libclang 18.1.1), `f4_classes.py` and `f5_compile.py` in this folder. The outputs
are `classes.out`, `pairs.md`, `f5_any.out`, `f5_result_any.json` and `restored/`. This report was written
from the agent's report, because the agent could not write files.

Each function gets a key built from:
- node kinds in order;
- the canonical type of every expression and declaration;
- operator spellings;
- project identifiers, as role tokens numbered by first occurrence;
- library names, kept as they are;
- literals, as typed holes.

## F4: clone classes

6,156 functions have bodies in src/EnergyPlus. 5,965 were keyed; 191 have header bodies with no matching
.cc and were left out.

| Population | Functions | Classes | In classes of 2+ | Duplicates beyond the first |
|---|---|---|---|---|
| All keyed | 5,965 | 5,143 | 971 (16.3%) | 822 |
| 80 lines or fewer | 4,369 | 3,548 | 969 (22.2%) | 821 (untyped token probe: 907 of 4,545) |
| Over 12 AST items | 5,383 | 5,108 | 409 (7.6%) | 275 |

- Class sizes: 4,994 classes of one member, 85 of 2, 43 of 3–4, 15 of 5–9, 5 of 10–49 and 1 of 50+.
- The class of 50+ is 481 empty `init_constant_state` overrides. Without it, 490 functions (8.2%) sit in
  classes of 2+.
- The next largest classes are:
  - 21 weather getters in the API;
  - 17 and 17 callback registrations in the API;
  - 12 or fewer each of getters, setters and init forwards.
- Real equations are rare: 6 Khalifa convection equations and 5 SQLite inserts.

**Verdict.** The ≥10% criterion is met on the raw count (16.3%), but fails once trivial bodies are excluded
(7.6–8.2%).

## False-merge check

30 sampled pairs (pairs.md, seed 4; pairs 4 and 19 are the same pair reversed): all 30 are correct under one
translation with the names restored, and there are no false merges. Five pairs (6, 8, 12, 16, 25) are
correct only when their differing literals are restored too.

## F5: compile half

| Run | Restorations | Compile |
|---|---|---|
| Brief: classes with exactly one stored member | 3 | 3/3 |
| `--any`: the lowest-numbered stored member is the source | 614, from 57 bodies | **614/614 (100%)**, including 86 bodies over 12 AST items |

- An earlier run compiled 612 of 614: parameters with a keyword suffix (`p_min_`) were mapped wrongly. The
  spelling is now taken from the declaration.
- 441 targets already had a stored body. For 429 of them, the restored body is identical to the stored one
  (67 of the 79 non-trivial ones).
- Two literal differences could not be placed. Those bodies compile but would give wrong values, and only
  replay would catch them.
- The replay half was not run, because replay is not validated yet.

## What it means

Exact typed clones save 822 of 5,965 LLM calls (14%) on EnergyPlus, almost all of them on trivial code.
Reuse is mechanically sound: restored bodies compile and match independent translations.

A bigger saving would need near-clones (F-rank 14) or statement-level reuse (F6).
