# 100 optimisation methods for the porting brief

Each method is a gene or operator to try in later generations. **Lever** says what it is meant
to move: **F** fixed cost per agent (the floor, now 16.8k for `mojo-porter`), **M** marginal tokens
per Rust token (now ~4.4), **R** repair rounds, **L** output length, **Q** quality (cases,
`--Werror`, idiomatic Mojo), **S** the search itself. Measured results so far are in `runs.json`.

## Fixed cost per agent (the floor)

| # | Method | Lever |
| --- | --- | --- |
| 1 | Run the porter with no project `CLAUDE.md` in reach (start it from a folder outside the repo) | F |
| 2 | Keep `docs/pitfalls.md` out of the porter's context (it is 30 KB of the floor) | F |
| 3 | Keep the auto-memory index out of the porter's context | F |
| 4 | Give the agent no tools at all, so no tool schemas load | F |
| 5 | Shorten the agent's own system prompt to the Mojo rules only | F |
| 6 | Use an agent type without the skills and agent-type listings | F |
| 7 | Call the model API directly from a script (no agent harness): floor = brief only | F |
| 8 | Reuse one warm agent across units with follow-up messages (pays the floor once) | F, M |
| 9 | Use prompt caching on the shared prefix (rules + helper signatures) | F |
| 10 | Put the stable parts first and the unit-specific Rust last, so the cache hits | F |
| 11 | Measure the floor of each candidate agent type with a one-word probe before using it | F, S |
| 12 | Strip markdown and prose from the rules so they cost fewer tokens | F |
| 13 | One shared rules file read once per batch, not per unit | F |
| 14 | Use the smallest model that keeps quality for the floor-heavy probe-like tasks | F |
| 15 | Count the orchestrator's own tokens per unit and include them in fitness | S |

## Batching and scheduling

| # | Method | Lever |
| --- | --- | --- |
| 16 | Batch more units per call (3 → 5 → 10) until quality drops | F |
| 17 | Batch by size: fill each call to a token budget instead of a unit count | F |
| 18 | Batch units that share helpers, so their signatures are given once | M |
| 19 | Batch a module with its callers, so shared types are written once | M, L |
| 20 | Order units from leaf to root so later ones import the earlier ports | M, L |
| 21 | Split a large module into function-sized pieces, each a batch item | Q |
| 22 | Port whole files rather than functions when the file is under a size limit | M |
| 23 | Run batches in parallel, one per independent group | S (time) |
| 24 | Give each batch item a marker line and parse them out mechanically | M |
| 25 | Retry only the failing items of a batch, not the whole batch | R |
| 26 | Stop a batch from growing when its first-try pass rate falls under a threshold | Q |
| 27 | Put the hardest unit first in a batch, while the model's attention is fresh | Q |
| 28 | Put similar units next to each other so patterns are reused | L |

## What the brief carries

| # | Method | Lever |
| --- | --- | --- |
| 29 | Paste the Rust with comments and tests stripped | M |
| 30 | Paste only the public functions and what they call | M |
| 31 | Give the Rust tests as the spec instead of the source | M, Q |
| 32 | Give recorded cases (inputs and outputs) as the spec | Q |
| 33 | Give both the Rust and 3–5 tricky cases | Q |
| 34 | Give exact helper signatures, never "read the file" | M |
| 35 | Give one worked Mojo example of the target style | L, Q |
| 36 | A Mojo API cheat-sheet limited to what the unit needs (strings, lists, JSON) | R |
| 37 | A list of Rust-to-Mojo traps (integer division, UTF-16 lengths, `trim` vs `strip`) | Q |
| 38 | Name the existing Mojo modules the port should import instead of rewriting | L |
| 39 | Say which serde/format behaviours must be byte-identical | Q |
| 40 | Drop the "why" from the brief; keep only the "what" | M |
| 41 | Compress the brief to terse imperative lines | M |
| 42 | Remove everything the agent's system prompt already says | M |
| 43 | Give the target file's signatures as a stub to fill in | Q, R |
| 44 | Give the previous generation's best port of a similar unit as a template | L |
| 45 | State the length target (e.g. "at most the Rust's code tokens") | L |

## Output channel and format

| # | Method | Lever |
| --- | --- | --- |
| 46 | Code in the reply, never a Write tool call | M |
| 47 | Forbid any prose after the code | M |
| 48 | A diff against a stub instead of a whole file | M |
| 49 | Only function bodies; the orchestrator adds imports and signatures | M, L |
| 50 | One file per batch, split by markers | F |
| 51 | Ask for no blank lines beyond what `mojo format` needs; format afterwards | M |
| 52 | Run `mojo format` on the output so length counts formatted code | L, Q |
| 53 | Strip a stray fence or note mechanically instead of re-asking | R |
| 54 | Cap the output length with a stop sequence after the last marker | M |
| 55 | Ask for the shortest of two variants only when the first is over budget | L |

## Verification and repair

| # | Method | Lever |
| --- | --- | --- |
| 56 | External judge only; the agent never compiles | M |
| 57 | One repair round with the compiler error only | R |
| 58 | Repair with the error plus the offending lines, not the whole file | M |
| 59 | Repair in a fresh cheap call that sees only the failing function | M, R |
| 60 | Fix known error patterns mechanically (f-strings, `len(String)`) before asking | R |
| 61 | Add each new failure as a rule in the agent's system prompt | R |
| 62 | Pre-compile a syntax check locally before the full judge | R |
| 63 | Run the full case set only after the build passes | S (time) |
| 64 | Fuzz the port against the Rust after it passes the recorded cases | Q |
| 65 | Score partial credit (cases passed) so near-misses can be bred | S |
| 66 | Reject a port that passes by special-casing the cases (scan for literal case data) | Q |
| 67 | Check `mojo format` cleanliness as part of quality | Q |
| 68 | Check for needless Python interop as a quality penalty | Q |

## Model and decoding

| # | Method | Lever |
| --- | --- | --- |
| 69 | Sonnet for routine units, Opus only for units that failed twice | M, Q |
| 70 | Haiku for tiny pure functions, with the rules in the system prompt | M |
| 71 | Low reasoning effort for mechanical translation | M |
| 72 | Higher effort only for units with parsing or float traps | Q |
| 73 | Sample two cheap candidates and keep the one that passes | Q, R |
| 74 | Let the model pick its own effort by unit size | M |
| 75 | Temperature 0 for reproducible ports (where settable) | S |
| 76 | Compare models on the same batch to find each one's error profile | S |

## Code shortness and quality

| # | Method | Lever |
| --- | --- | --- |
| 77 | One string literal over concatenation | L |
| 78 | No helper used once | L |
| 79 | Parse inputs once | L, Q |
| 80 | Reuse existing helpers (`json.mojo`, `json_text.mojo`) over hand-written code | L |
| 81 | Table-driven code instead of repeated branches | L |
| 82 | Early returns instead of nested branches | L |
| 83 | No defensive checks the Rust does not make | L |
| 84 | Typed values instead of Python interop | Q |
| 85 | A shortening pass: a second cheap call that only shortens a passing port | L |
| 86 | Accept a shortening only if the judge still passes | Q |
| 87 | Penalise length above 1.0x the Rust in fitness | L |
| 88 | Penalise lines over 100 characters, so short-line tricks do not game the count | Q |

## The search itself

| # | Method | Lever |
| --- | --- | --- |
| 89 | Pareto selection on efficiency and length among passing briefs | S |
| 90 | Normalise efficiency by Rust tokens ported, never by output tokens | S |
| 91 | Run each genome on at least three units to avoid tuning to one file | S |
| 92 | Repeat the best genome to measure run-to-run noise before trusting a gain | S |
| 93 | Change one gene per child so each effect is attributable | S |
| 94 | Crossover between the two Pareto parents gene by gene | S |
| 95 | Keep an elite: the best genome is re-run unchanged in each generation | S |
| 96 | Tournament selection when the population grows beyond 6 | S |
| 97 | Stop when two generations improve under 10% | S |
| 98 | Bandit allocation: give more runs to genomes that keep winning | S |
| 99 | Fit a cost model (floor + rate × Rust tokens) and predict before running | S |
| 100 | Spend a fixed token budget per generation and report the best per budget | S |

## Where to start (inferred from gens 0–3)

The floor is 75–95% of a single-unit run, so floor methods (1–10) and batching (16–20) come
first. Expected order of gain: 7 or 8 (pay the floor once or not at all) > 16–17 (bigger batches)
> 1–3 (a smaller floor) > 29–31 (a smaller marginal) > 85 (shorter code).
