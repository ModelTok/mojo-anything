# Evolving the porting brief

Goal: find the subagent brief (the genome) that ports Rust to Mojo with the most code per token
spent, the shortest code and the highest quality, then use it on issue 11's remaining ~25k Rust
lines.

## Fitness

Measured by `evolve/eval.py <candidate> <agent tokens>` against the Phase 1 binary's own answers.

1. **Quality (hard constraint):** builds with `--Werror` and passes 16/16 cases
   (`cases_mcp_prompts.jsonl`, byte-identical to Rust). A candidate that fails is dead,
   whatever its other scores. Soft quality: `mojo format` clean, no needless Python interop,
   no repeated work (gen 0 parses the arguments twice).
2. **Efficiency (maximise):** pure-code tokens of the output ÷ total agent tokens. Pure code
   leaves out blank lines, comments and docstrings.
3. **Shortness (minimise):** pure-code tokens of the output ÷ pure-code tokens of the Rust
   source (gen 0: 1050 / 889 = 1.18).

Selection is on the Pareto front of 2 and 3 among the survivors of 1. Ties go to fewer tool calls.

## Generation 0 (baseline)

16/16 cases, 92 code lines, 1050 code tokens, 102,486 agent tokens, 12 tool calls:
**efficiency 1.02%**, length 1.18x. See `gen0/`.

Where the tokens went: every tool call re-sends the whole context (the agent's system prompt,
the brief, every file it read, every build log). 12 calls × ~8.5k tokens ≈ 102k. The code itself
is ~1k. So the lever is the number of turns and what each turn carries, not the wording of
the code.

## Genes

| Gene | Alleles |
| --- | --- |
| context | `read` (agent reads files) / `inline` (Rust source + the exact helper signatures pasted into the brief) |
| verify | `self` (agent compiles and checks) / `external` (agent writes once; `eval.py` judges; at most one repair message with the failing cases) |
| channel | `write` (agent writes the file) / `reply` (code in the final reply; the orchestrator writes it) |
| model | opus / sonnet / haiku |
| batch | 1 unit / 3 units per agent |
| style | `terse` ("code only") / `short` ("fewest lines: one literal over concatenation, no helper used once, parse once") |

## Generation 1 (6 individuals, one gene changed at a time from B)

| Id | context | verify | channel | model | style | Tests |
| --- | --- | --- | --- | --- | --- | --- |
| A | read | self | write | opus | terse | gen 0 again: run-to-run noise |
| B | inline | self | write | opus | short | context + style |
| C | inline | external | write | opus | short | dropping the agent's own build loop |
| D | inline | external | reply | opus | short | no Write turn |
| E | = D | | | sonnet | | cheaper model, same tokens? |
| F | = D | | | haiku | | smallest model |

All on `src/mcp_prompts.rs`, so the scores compare. Each individual is a fresh subagent; its
`subagent_tokens` from the completion notice is the denominator. The orchestrator's own tokens
(writing briefs, running `eval.py`) are logged beside it, since at scale they count too.

Expected: B ~3%, C–F ~5–15% (2–3 turns instead of 12). If D–F pass at under ~15k tokens, the
floor is the subagent's own fixed start-up cost, and batching is the next lever.

## Generation 2 and after

- **Selection:** keep the Pareto front of gen 1 survivors (at most 2 parents).
- **Crossover:** combine the parents' alleles gene by gene.
- **Mutation:** change one gene per child (batch 3, a tool budget of 2 calls, the Rust tests
  pasted as the spec instead of source, a Mojo idiom cheat-sheet in the brief).
- **Guard against overfitting:** from gen 2 on, every individual also ports a second unit with
  its own evaluator (a harder one: `src/fuzz.rs` pure helpers or `src/tolerance.rs`), and
  fitness is the mean over both.
- **Stop:** when two generations in a row improve efficiency by under 10% relative. Then the
  best genome is the brief for issue 11, run unit by unit, each port judged by the recording.

## Budget

Gen 1: 6 agents, estimated 100–250k agent tokens in all (A alone ~100k), plus orchestration.
