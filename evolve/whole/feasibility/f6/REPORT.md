# F6: idiom coverage (2026-11-30)

Measured by `mine.py --jobs 4` (libclang 18.1.1; 616 s) and `analyse.py` in this folder. Outputs are
`coverage.json` and `top_idioms.json`. The run covered 301 units and 5,974 of 6,156 bodies in
src/EnergyPlus, with no parse errors. 182 header bodies have no matching .cc and were skipped.

Idioms are typed AST sub-trees:
- identifiers are replaced by role tokens;
- library and operator names are kept;
- literals become typed holes;
- nested statements become `S`.

Each cell gives the in-sample coverage first. The held-out figure after the slash comes from idioms mined
on half the units, by a hash split, and measured on the other half.

## Statement nodes (326,815)

| depth | top 100 | top 1,000 | top 10,000 |
|---|---|---|---|
| 2 | 45.3 / 43.8% | **68.4 / 57.7%** | 91.4 / 64.8% |
| 3 | 27.2 / 24.9% | **46.1 / 34.2%** | 74.9 / 43.4% |
| 4 | 27.9 / 25.6% | 46.0 / 34.1% | 73.2 / 40.8% |

Expression nodes (1,989,213), depth 3: the top 100 / 1,000 / 10,000 cover 48.6 / 69.2 / 87.6% in-sample
and 45.8 / 57.0 / 66.9% held out.

## Functions a rule-only translator could finish (depth 2)

- Every statement within the top 50: 0.47% of functions in-sample (26), 0.46% held out (11).
- Within the top 500: 5.8% (320) / 4.2% (101).
- Depth 3: 0.8% and 1.2–1.4%.

These functions are tiny getters, holding 0.02–1.5% of all statements.

## Top idioms

The 50 most common statement idioms (depth 2) cover 41% of statement nodes. Examples:
- `ShowSevereError(state, std::format(...))` ~12,200
- `ShowContinueError(state, "...")` 10,174
- `errorsFound = true` 7,133
- `Real64 x;` 6,100
- `for (int i = a; i <= b; ++i)` 4,675

Most of the rest are comparisons in `if`, `double` arithmetic assignments, and `break`/`continue`.

Most of the 50 could take a fixed template. Some need context:
- ObjexxFCL `a(i)`, which stays 1-based;
- `state.dataX->f`;
- `std::format` specs;
- a 32-bit `int` against Mojo's `Int`;
- uninitialised declarations;
- a loop variable still used after the loop;
- the default arguments of the `Show*` calls.

## Verdict

**Pass.** The top 1,000 idioms cover at least 30% of statements: 68% in-sample and 58% held out at depth 2,
and 46% / 34% at depth 3.

Rules can translate a large share of statements inside a guided port, as pre-translated statements or as
templates in the prompt. A rule-only translator would finish only about 1–5% of functions.

The figures are from the agent's report. The tables are in `coverage.json`.
