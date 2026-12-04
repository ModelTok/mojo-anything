# Generation 3 results (2026-11-26)

All individuals ran on the lean `mojo-porter` agent (Sonnet, Mojo 1.2 rules in its system
prompt, no tool calls). The brief (genome H) is gen 2's G minus the Mojo rules: "Port this Rust
to one Mojo file `<name>`. Fewest lines: one literal over concatenation, no helper used once,
parse once.", the exported Mojo signatures, the importable helper signatures, then the Rust.

Second unit and evaluator: `src/codegen_py.rs` (`rust_literal`) and `src/codegen_batch.rs`
(`Batch::parse` as `parse_batch`, `pascal`), neither in `tool/src/mojo_anything/`. Cases:
`evolve/cases_rust_literal.jsonl` (47 `rust_literal`, 13 `pascal`, 8 `parse_batch`, with Rust
parsing traps: `_1`, `1.e5`, `inf`, `nan`, `1.5e400`, i64 overflow, `0x10`, mismatched quotes,
`ß`, `ż`). Reference answers come from `~/ma-scratch/ref2`, a Rust binary linked against this
crate (`target/debug/ref2`); judge: `evolve/eval2.py <py|batch> <candidate>`. All gen 3 runs are in `gen3/run.json`, merged into `evolve/runs.json` by
`collect.py`. Shared helpers:
`evolve/eval_common.py` (`rust_pure` counts the Rust without comments and tests; it gives
mcp_prompts 889, as gen 0–2 used).

## Scores

Efficiency = Rust pure-code tokens ported ÷ agent tokens. Length = output code tokens ÷ Rust
code tokens. No individual needed a repair round.

| Id | Unit(s) | Agent tokens | Tool calls | Code lines | Code tokens | Rust tokens | Length | Efficiency | Pass |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| H | mcp_prompts | 19,950 | 0 | 42 | 836 | 889 | 0.94x | 4.46% | 16/16 |
| I | codegen_py | 18,429 | 0 | 31 | 272 | 261 | 1.04x | 1.42% | 47/47 |
| K | codegen_batch | 17,699 | 0 | 22 | 171 | 213 | 0.80x | 1.20% | 21/21 |
| **J** | all three, one call | **22,872** | 0 | 108 | 1,329 | 1,363 | 0.98x | **5.96%** | 16/16, 47/47, 21/21 |
| Floor probe | reply "ok" | 16,753 | 0 | | | | | | |

H, I and K together: 56,078 tokens for the same 1,363 Rust tokens (2.43%, length 0.94x). The
batch did it in 22,872: 2.45x the efficiency, at 0.04x more length. Rust tokens count only what
was ported (`rust_literal`, not `has_literal_default`, which needs the TS `Param` type).

## Findings

1. **Quality holds without repairs.** Six ports, three units, 168 case answers, first try, all
   with `--Werror`. The rules in the system prompt removed gen 2's `len()` failure, and nothing
   new failed, so no Mojo rule is added. The Rust parsing traps (`atol` and `Int(...)` against
   `parse::<i64>`, `atof`/`Float64` against `parse::<f64>`, `ß` → `SS`) all matched.
2. **The floor is 16.8k, not 4.5k.** `mojo-porter` loads the global and project `CLAUDE.md`,
   `docs/pitfalls.md` (30 KB, imported by the project `CLAUDE.md`) and `MEMORY.md`, as the probe
   confirmed; `web-fetch` (gen 2) did not. The floor is 75–95% of every single-unit run.
3. **Above the floor, a unit costs ~4.4 agent tokens per Rust token** (H 3,197 over the floor for
   889; J 6,119 for 1,363). Efficiency above the floor: H 28%, I 16%, K 22%, J 22%.
4. **Batching spreads the floor as predicted.** Three units cost one floor plus the three
   marginals; the marker protocol (`#### FILE <name>.mojo`) parsed cleanly.
5. **Batching does not shorten code.** J's `list()` was split into a parenthesised multi-line
   literal (868 vs H's 836 tokens) and its `Batch` has a hand-written `__init__` (203 vs 171);
   its `rust_literal` was shorter (258 vs 272). Noise of ±10% per unit.
6. **Three of four single runs added a prose note** ("not compiled or tested") despite "code
   only". It costs a few output tokens and has to be stripped by hand; `mojo-porter.md` now
   forbids it.

## Pareto front

Across genomes (pooled over the three units): **J's batch genome** (5.96%, 0.98x) and **H's
single-unit genome** (2.43%, 0.94x). `collect.py`'s per-individual front (across units, so only
indicative) is H, K and J, with gen 1's E. Per unit, H is shortest on mcp_prompts, J on codegen_py,
K on codegen_batch. J is the parent of gen 4; H's "one literal" wording is kept because J
broke it under `mojo format`-like wrapping.

## Generation 4 plan

- **Cut the floor (largest lever).** 12k of the 16.8k is instruction files the porter does not
  need. Options: move `@docs/pitfalls.md` out of the auto-loaded `CLAUDE.md` (a repo decision
  for the user), or find an agent setting or a direct API call that starts without project
  instructions. Re-probe with "ok" after. At a 4.5k floor, H alone would be ~11%.
- **Bigger batches of real units.** At this floor and 4.4 tokens per Rust token, a batch of
  10k Rust tokens (~11 units like mcp_prompts) projects to ~16% (~20% at a 4.5k floor); the
  ceiling is ~22%. Batch size is bounded by the reply's output limit (code is ~1:1 with Rust).
- **Judge at scale.** Hand-written evaluators do not scale to 25k lines: use each unit's own
  Rust tests (ported to a Mojo test driver) or the MCP/CLI recording as the judge, and keep one
  repair round per batch that sends only the failing file's build error.
- Keep model, style and the marker protocol fixed; change one gene at a time.
