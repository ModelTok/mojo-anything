# Generation 2 results (2026-11-26)

The lean agent definition `.claude/agents/mojo-porter.md` (in the Windows checkout) only loads
in a new session, so G ran on an existing lean agent, `web-fetch` (one tool), with E's genome
plus the Mojo 1.2 rules pasted into the brief.

| Run | Agent tokens | Result |
| --- | --- | --- |
| Floor probe (`web-fetch`, reply "ok") | 4,477 | the lean agent's fixed cost (general-purpose: ~72,000) |
| G, first answer | 11,063 | 40 lines, 836 code tokens; build failed: `len()` on a `String` |
| G, repair round | ~12,000 (estimated: the resumed run reported no usage) | fixed |
| **G total** | **~23,100** | 16/16, 839 code tokens, 0.94x the Rust |

Efficiency (Rust tokens ported ÷ agent tokens): **3.8%** with the repair, **8.0%** for the first
answer alone. Gen 1's best was 1.22% (E). The lean floor is 16x lower; one missed Mojo rule
halved the gain.

The rule G missed (`len()` on a `String`; use `byte_length()`) is added to `mojo-porter.md`.

## Generation 3

- Run on `mojo-porter` itself (new session): its rules are in the system prompt, so the brief
  shrinks to the spec and the helper signatures.
- Batch: 3–5 units per agent, each with an evaluator, to test whether the floor spreads.
- Second unit with its own evaluator, so the brief is not tuned to `mcp_prompts.rs`.
- Expected: ~8–10% for one unit with no repair, ~15–25% with batching.
