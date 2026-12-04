# Generation 1 results (2026-11-26)

Unit: `src/mcp_prompts.rs`, 889 pure-code tokens of Rust. All six pass 16/16 after at most one
repair round. Agent tokens are `subagent_tokens` from the completion notices; a repair round's
run is added to the first (C, F).

| Id | Genome | Tools | Agent tokens | Code lines | Code tokens | Length vs Rust | Code % | Rust ported % |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A | read, self, write, opus, terse (control) | 10 | 102,464 | 155 | 1,516 | 1.71x | 1.48 | 0.87 |
| B | inline, self, write, opus, short | 6 | 96,125 | 34 | 806 | 0.91x | 0.84 | 0.92 |
| C | inline, external, write, opus, short | 1+3 | 188,251 | 43 | 864 | 0.97x | 0.46 | 0.47 |
| D | inline, external, reply, opus, short | 0 | 73,634 | 36 | 819 | 0.92x | 1.11 | 1.21 |
| E | = D on sonnet | 0 | 72,695 | 40 | 812 | 0.91x | 1.12 | **1.22** |
| F | = D on haiku | 0+0 | 165,089 | 43 | 873 | 0.98x | 0.53 | 0.54 |

Failures before repair: C built a `List` the compiler would not copy; F used f-strings, which
Mojo 1.2 does not have.

## Findings

1. **A fixed floor of ~72k tokens.** D and E used no tools and still spent 72–74k: that is the
   general-purpose subagent's start-up context (system prompt, tool schemas, the skill and
   agent lists, MCP instructions), paid once per agent. The code is ~1% of it. Turns add on
   top (A: ~3k per tool call), but the floor dominates.
2. **"Code %" rewards long code.** A scores highest on code % because it wrote 1.7x the Rust.
   From gen 2, efficiency is **Rust tokens ported ÷ agent tokens**, with length as a separate
   objective, so verbosity cannot buy fitness.
3. **Inline context + "short" style halves the code** (A 1,516 → B–F ~810 tokens, 0.91x the
   Rust) with no quality loss.
4. **Self-checking and repair rounds cost more than they save.** A repair round re-pays the
   floor (C, F doubled). A Mojo 1.2 cheat-sheet in the brief (no f-strings, how to copy a
   `List`) should prevent the errors instead.
5. **The model hardly changes token count** (D 73.6k, E 72.7k); Haiku made an error that cost a
   second floor.

Pareto front: E (best efficiency, shortest) and D. Parents of gen 2: E, D.

## Generation 2 levers, by expected gain

1. **Batch:** many units per agent spreads the 72k floor. 10 units of ~900 tokens each would
   take efficiency from ~1.2% to ~10%.
2. **Lean agent:** a dedicated agent type with no tools, no skills and a short system prompt
   lowers the floor itself. It needs a `.claude/agents/<name>.md` definition (a new persistent
   config file, so it waits for the user's go-ahead).
3. **Cheat-sheet gene:** the Mojo 1.2 rules the failures hit, added to the brief, to keep the
   repair rate at 0.
