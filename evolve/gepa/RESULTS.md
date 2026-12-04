# GEPA on from-cpp.md, run 1 (2026-11-26)

`evolve/gepa_cpp.py`: GEPA 0.1.4, reflection by Sonnet 5.5 (low), task model Haiku 5.5 (no thinking,
core pack + candidate C++ pack, no repair rounds), merge on, 150 metric calls, $0.30 cap.
Train 27 and val 9 units from the transpilers frozen set; test = the 6 C++ units of gens 6-8,
never shown to GEPA. Spent $0.174 ($0.021 task, $0.152 reflection); 33 iterations, 7 reflections,
5 candidates.

| Pack | Val (9 units) | Test: mean case share | Test: units all passing | Size |
|---|---|---|---|---|
| seed `from-cpp.md` | 0.889 | **0.778** | **4 of 6** | 2,523 chars |
| GEPA best (`gepa/from-cpp.gepa1.md`) | **1.000** | 0.653 | 3 of 6 | 4,947 chars |

Two test samples each; Haiku gave identical answers both times.

## What happened

- **It overfitted.** Val rose from 0.889 to 1.0 (one unit), while the held-out test fell: `merge_sum`
  went from 12/12 to 3/12.
- **The cause is a rule GEPA added**: "a function that indexes a `Dict` with `m[k]` must also be
  `raises`". Haiku then wrote `m[target]`, which raises `DictKeyError` where C++'s `m[target]` inserts
  and returns 0.
- **It added a wrong fact**: "Integer `/` in C++ becomes `//` in Mojo". That holds for non-negative
  numbers only; C++ truncates toward zero and Mojo's `//` floors (the `TimeSpan` trap). Both packs
  scored 22/33 on `TimeSpan` (without repair rounds), so neither teaches it.
- **It wrote failure-specific notes** ("A past build failed with ... on a generic `Maybe[dt]`"), which
  cost tokens on every call and generalise poorly. The pack doubled to 4,947 characters, just under
  the 2x length penalty.
- **`Triple` (template trait bounds) failed with both packs**: no train failure taught
  `Comparable & Copyable & Deinitable`.

## Why, and what to change for run 2

1. The val set was too easy (the seed already scored 0.889), so one unit decided the winner. Use
   harder val units: maps with default insertion, negative division, generics with trait bounds.
2. Reflection had no way to check facts. Add a fact check: every Mojo snippet in a candidate pack must
   build (as `check_knowledge.py` does for the packs), or the candidate scores 0.
3. Feedback lacked the C++ semantics behind a failure. For wrong values, show the C++ line that
   produced the expected value.
4. Accept a candidate only when it does not lower any unit's val score, not only when the mean rises.

The winner was not added to the Optuna search (`knowledge/from-cpp.v2.md` was moved to
`gepa/from-cpp.gepa1.md`), because it lost on the held-out test.

# GEPA on from-cpp.md, run 2 (2026-11-26)

Same models and budget shape, $0.20 cap; files in `gepa/run2/`. The four fixes: 7 new hard units
(maps that insert defaults, negative division, generics with trait bounds; 3 train, 4 val), a fact
check (`check_pack.py`: every Mojo example in a candidate builds with each function referenced, or
the candidate scores 0), the C++ driver shown in feedback, and a winner that loses no val unit.
Spent $0.166 ($0.018 task, $0.149 reflection); 6 reflections, 4 candidates, all passed the fact check.

| Pack | Val (9 units) | Test: mean case share | Test samples | Size |
|---|---|---|---|---|
| seed `from-cpp.md` | 0.567 | 0.778 | 4 of 6 units, twice | 2,523 chars |
| winner (`gepa/run2/winner.md`) | **0.667** | **0.806** | 5 of 6, then 4 of 6 | 4,655 chars |

- **It learned the C++ semantics the feedback pointed at**: `operator[]` on a missing key inserts
  (val `stock_after` 0.5 to 1.0; held-out `merge_sum` stays 12/12), and C++ `/` and `%` truncate
  toward zero, with the exact correction (val `bucket_index` 0.6 to 1.0; held-out `TimeSpan` 33/33 in
  one of two samples, 22/33 in the other).
- **Generics are still unsolved**: val `max_of3`, `Stack_generic` and held-out `Triple` scored 0
  with every candidate. The pack still suggests `[T: Copyable & Movable]`, which Mojo 1.2 rejects as a
  redundant composition; the fact check cannot see inline snippets, and no example uses a generic.
- **No val unit got worse**, so the winner is the top candidate, and it does not lose on the test:
  promoted to `knowledge/from-cpp.v2.md`, which switches on the Optuna `cpp_pack` gene.
- **Cost of the pack**: 1.8 times the seed's length, about 600 more prompt tokens per C++ call.
- Found on the way: Mojo does not type-check a function nothing refers to, so an example built with a
  bare `import` only proves it parses. `check_pack.py` refers to every non-generic function and
  method; all existing packs pass it. `check_knowledge.py` still builds with a bare import.
