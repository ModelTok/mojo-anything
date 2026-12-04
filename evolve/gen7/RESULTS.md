# Generation 7: repeats, Sonnet without packs, harder C++, shortness gene (2026-11-26)

OpenRouter, batch mode, up to 2 repair rounds, 8,000 output tokens per call, $0.10 cap per genome.
13 genomes, $0.1283; OpenRouter spend to date about $0.44 of $5. Gen 6's six units unless noted.

## Is a knowledge pack worth it? (Haiku 5.5, no thinking; gen 6 and gen 7 together)

| Packs | Passed | Runs | Repairs | Mean tokens | Mean cost | Ported per token |
|---|---|---|---|---|---|---|
| core + lang (A1, R1a-c) | **4 of 4** | gen 6, 7 | 0, 1, 1, 2 | 19,037 | $0.0037 | 6.6-15.7% |
| core only (A2, R2a-b) | 2 of 3 | gen 6, 7 | 2, 2, 2 | 19,018 | $0.0042 | 9.7% (passing) |
| none (A3, R3a-c) | 1 of 4 | gen 6, 7 | 2, 2, 2, 2 | 20,529 | $0.0049 | 10.4% (passing) |

- **The packs decide whether Haiku passes.** With no packs, 3 of 4 runs failed, all on the same Mojo
  1.2 fact: `cannot implicitly convert 'String' value to 'StringSpan'` (in `mcp_prompts` or
  `codegen_py`), which the core pack covers. With both packs every run passed.
- **Packs cost nothing extra**: runs with packs were cheaper on average, as fewer repairs offset the
  400-1,000 extra prompt tokens.
- **A1's 15.7% in gen 6 was its best draw**: the three repeats needed 1-2 repairs and ported 6.6-10.0%
  per token. One sample per genome overstated it; compare means from now on.

## Sonnet 5.5 without packs (S0) against Haiku with packs

| Setup | Passed | Repairs | Tokens | Cost | $ per 1k source tokens |
|---|---|---|---|---|---|
| Sonnet 5.5, low, no packs (S0) | yes | 2 | 17,916 | $0.0841 | $0.0494 |
| Sonnet 5.5, low, both packs (gen 6 A8) | yes | 1 | 20,222 | $0.0729 | $0.0428 |
| Haiku 5.5, both packs (mean of 4) | 4 of 4 | 1 | 19,037 | $0.0037 | $0.0021 |

Haiku with packs passes as reliably as Sonnet at about 1/23 of the cost. Sonnet does not need the
packs to pass, though it needed 2 repairs without them and 1 with them.

## Harder C++ units (merge_sum: map, Triple: template, TimeSpan: operators, negative division)

| Genome | merge_sum | Triple | TimeSpan | Cost |
|---|---|---|---|---|
| H1 Haiku, both packs | 12/12 | build fails | 33/33 | $0.0018 |
| H3 Haiku, no packs | 12/12 | build fails | 33/33 | $0.0018 |
| H4 DeepSeek v4.1 flash, both packs | 12/12 | build fails | 33/33 | $0.0010 |

- Every model handled C++ truncating division (`/`, `%` toward zero; Mojo's `//` and `%` floor).
- **The template separates nobody yet: all three failed `Triple` after 2 repairs** on Mojo trait
  names: `Copyable & Movable` is "redundant trait composition", `ImplicitlyDestructible` does not
  exist. A generic over `Comparable & Copyable & Deinitable` builds; the transpilers repo's own
  reference (`Comparable & ImplicitlyCopyable`) does not. `from-cpp.md` says nothing about trait
  bounds: the obvious next pack change.

## Shortness gene (K1: both packs + `--short`)

Passed, 1.464 times the source's tokens against 1.497 for the four both-packs runs: 2% shorter, inside
the spread between repeats. The rules did not shorten the code.

## Next (proposal)

1. Add trait bounds for generics to `from-cpp.md` (the passing `Triple` form), rerun H1, H3, H4.
2. Keep both packs as the default; drop the shortness gene or try a stronger form (a length budget
   per unit in tokens).
3. Two samples per genome at least; one sample hid A1's spread.
