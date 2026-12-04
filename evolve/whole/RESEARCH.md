# A generic any-language-to-Mojo harness: hypotheses, measured on EnergyPlus

Owner, 2026-11-30: the harness will transpile thousands of repositories, so every efficiency
counts. There is $50 of OpenRouter left to test approaches on EnergyPlus. The method must be generic
(any repository, any language, to Mojo). Every claim here carries the command that measured it.
Assumptions are checked before results are trusted.

## Assumptions to check (each one has failed or could fail)

| # | Assumption | Check | Status |
|---|---|---|---|
| A1 | The compile gate rejects every body that does not compile | gate bugs: capped passes; objexx/ not copied | **failed twice**. Fixed. Store re-verified: 253 of 1,933 dropped |
| A2 | `mojo package` checks what `mojo build` checks | probe/elab: plain bad calls are caught, but stdlib constraints that fire on instantiation (List iteration of a non-Copyable element) are not; a reference (`_ = f`) does not instantiate; guarded calls do | **failed**: second gate stage `elab.py` (guarded calls, one failure per build) |
| A3 | Recorded cases are deterministic | recorder: output path in args, run date in state, uninitialised memory; fixed with one out folder, libfaketime, MALLOC_PERTURB_, setarch -R, -ftrivial-auto-var-init=zero | **holds** after the fix (4 inputs, byte-identical twice); older case files are not comparable |
| A4 | The codec loads and dumps a value unchanged | round trip of every recorded `this_before`/`state_before` without calling anything | open |
| A5 | Replay compares what it claims | mutation control (flipped operators must fail); count what is not compared | open |
| A6 | Function ids are stable across skeleton rebuilds | usr per id before/after the ObjexxFCL rebuild | **holds** (6,673/6,673) |
| A7 | Logged spend equals real spend | balance before/after wave2: 0.3802 vs 0.3803 | **holds** |
| A8 | A/B results (trim, anon) are valid | they ran under the broken gate (A1) | **invalid: rerun** |
| A9 | "Compiles" correlates with "correct" | replay pass rate of compiled bodies; F4616 off-by-one compiled | open |
| A11 | Store writes compose | scripts dumped their start-time copy at the end; a --no-store fill run erased 103 auto-fixed bodies and 8 drops | **failed**: every write now goes through store.py (lock, re-read, apply only the caller's changes, atomic rename, .log of each write) |
| A12 | The elaboration gate filled WSL's memory | /usr/bin/time: one elab build of 1,680 functions peaks at 2.4 GB | **false**: the recorder's 16 MB run did (2.3 GB per recording, nested before-strings); 3-4 elab builds can run at once |
| A10 | Prompt names help the model | ab3 (150 fns, seed 11, 1 repair, fixed gate; .build/ab3-*.log, ab3.balance): plain 10 -> 46/150 compile, $0.117; idioms 12 -> 49, $0.125; anon 8 -> 34, $0.090; anon+idioms 6 -> 25, $0.094. $ per compiling body: 0.0025, 0.0026, 0.0026, 0.0037 | **holds**: anonymising cuts cost 23% but compiles 26% fewer; idiom examples +3 bodies (noise at n=150). Replay not run |

## Efficiency hypotheses (generic levers, cost per correct function)

| # | Hypothesis | Generic because | Experiment on EnergyPlus |
|---|---|---|---|
| H1 | Trimmed context (members used only) is as good as full and cheaper | any typed language | rerun A/B with the fixed gate, then replay |
| H2 | Anonymised names cut tokens and expose structural duplicates; one translation serves all duplicates | names are the bulk of any code | A/B with the fixed gate, then replay; count duplicates; reuse by restoring each function's own names |
| H3 | **Measured: 33 of 253 failing bodies (13%) compile after autofix.py, $0**, with a clean final check required (an earlier 103/253 lacked that check: fixed bodies revealed their next error, most often `use of invalidated interior reference`, 62). Deterministic post-pass fixes (e.g. `true` to `True`, `&&` to `and`, `->` to `.value()[]`) remove the commonest compile errors at zero cost | compiler error histograms are language-pair specific but mechanical | histogram of compile errors over all rounds; rewrite rules; re-check |
| H4 | **Measured 2026-11-30: gemma4 12B (local, RTX 5060 Ti) compiles 54/150 first try (36%) vs DeepSeek v4.1 Flash 96/150 (64%) first try, 116/150 after 1 repair for $0.0560 (base3, fixed gate), at $0 and 6.8 s per function (313 output tokens).** qwen3.5 4B: 46/150 at 4.6 s per function (332 tokens). Every local success (56 between the two) is also a DeepSeek success: the local models add no coverage, only a ~9% saving on easy, already cheap functions. A free local model on this machine's GPU does part of the work | local inference costs nothing per call | Ollama coder model vs DeepSeek Flash on the same set |
| H5 | Batching several functions per call amortises the system prompt | the rules are about 1,200 of about 1,800 prompt tokens | k = 1, 4, 8 functions per call |
| H6 | Leaf-first call-graph order raises the pass rate (callees exist and are verified) | any call graph | wave order vs random order |
| H7 | **Estimated 2026-11-30 (from per-id results, no new spend): gemma4 12B first, DeepSeek on the rest gives the same 116/150 for $0.0512 vs $0.0560 (-9%), plus ~17 min GPU. All 54 gemma successes are a subset of DeepSeek's: the local model solves only the short functions that are cheap anyway.** A cheap model first, then a stronger model only on failures, minimises cost per correct function | model price spread | cascade vs single model |
| H8 | Mechanical AST translation handles a measurable share without an LLM | libclang / tree-sitter ASTs exist for most languages | statement-level translator on the simplest functions |

## Further methods, ordered by expected value (for thousands of repositories)

Value = expected cut in cost per *verified* function × how generic it is ÷ effort. A1-A5 come before all
of them: without a sound gate none of them can be measured. Literature names are from memory and were
not re-read; check them before citing numbers.

| Rank | Method | Why it is worth this rank | Status | First experiment |
|---|---|---|---|---|
| 1 | Replay-driven repair: failing recorded cases go back to the model | turns "compiles" into "correct"; the off-by-one class is invisible otherwise | recorder + replay built, not validated | after A3-A5: repair round fed with the first differing path |
| 2 | Typed AST clone classes: translate one per class, restore names per instance, verify every instance | 907/4,545 (20%) identical after renaming, measured; grows across repos | measured only | libclang typed, order-preserving keys; count classes; reuse on one wave |
| 3 | Mined idiom rules: frequent typed sub-trees translated once, a deterministic translator learned from the repo | $0 per use, deterministic, transfers between repos of one language | idea | coverage curve: share of statement nodes covered by the top 100/1k/10k idioms |
| 4 | Content-addressed cache keyed on the normalised input (anonymised typed AST + context) | re-runs and other repos with the same shape cost nothing | store keyed by USR only | key the store on the normalised form; hit rate on a second repo |
| 5 | Retrieval of verified examples (AST similarity or embeddings) as few-shot | usually raises first-try rate for little prompt cost | idea | A/B: 0 vs 2 retrieved verified pairs |
| 6 | Mechanical post-fix passes from the compile-error histogram | free; removes the commonest repairs | idea (H3) | histogram over all rounds; rules; recheck |
| 7 | Model cascade, with a free local GPU model first (RTX 5060 Ti 16 GB) | biggest per-call price cut if the local pass rate is useful | idea (H4, H7) | local coder model vs DeepSeek Flash on the same set |
| 8 | Dependency (leaf-first) order | verified callees in context and in replay | planned (H6) | wave order vs random |
| 9 | Several functions per call | amortises the cached rules (~1,200 of ~1,800 prompt tokens) | idea (H5) | k = 1, 4, 8 |
| 10 | Neutral IR front ends (one per language, one Mojo back end), as in the transpilers repo's HIR/MIR/LIR | the generic part for "any language"; high effort | idea | map the type model and skeleton onto the IR for a second language |
| 11 | Fine-tuning a small local model on verified pairs | after a few repos most functions at $0; needs a corpus first | later | after ~10k verified pairs |
| 12 | Error-to-fix memory | turns repeated repairs into rules over time | idea | log (error, fix) pairs; reuse rate |
| 13 | Property/fuzz inputs beyond recorded cases | catches what sampled cases miss (libm needed 4.48 billion inputs) | done for libm only | fuzz the pure functions |
| 14 | Near-clone templates by anti-unification | larger than exact clones but holes can change types and control flow | idea | family sizes by tree-edit distance |
| 15 | Region slicing of long functions | unlocks the >80-line functions | idea | split at top-level statements; verify through the whole function |
| 16 | Sample k candidates, keep one that passes | only on failures: costs k times | idea | k = 3 on functions that failed twice |
| 17 | Formal equivalence for small pure functions (symbolic or LLVM IR comparison) | strong but narrow | idea | the "simple arithmetic" clone class |
| 18 | Constrained decoding to Mojo syntax | only with a local model; syntax errors are not the main failure | idea | after rank 7 |

## Feasibility tests ($0 on OpenRouter; outputs in evolve/whole/feasibility/<test>/)

| Test | Question | Pass criterion | Depends on |
|---|---|---|---|
| F1 | Do C++ (clang -O0 -emit-llvm) and Mojo (`--emit llvm`) give comparable IR for 20 pure scalar functions? | same scalar signature, no blocking intrinsics or hidden arguments | - | **pass**: 20/20 comparable; `raises` dropped and libm via external_call on the Mojo side (feasibility/f1-f3/REPORT.md) |
| F2 | Does Alive2 `alive-tv` prove or refute those pairs? | >= half decided (not timeout/unsupported); a mutant is refuted, a correct pair proven | F1 | **fail**: 17/40 decided (13 proven, 4 mutants refuted); every branchy or libm pair timed out |
| F3 | Does a wasm sandbox fuzz both sides (10^6 inputs each)? | 0 mismatches on correct pairs, every mutant caught, agrees with replay | F1 | **pass**: 19/20 bodies 0 mismatches, 20/20 mutants caught, a real NaN bug found in VB_SLAT_RADIUS_RATIO (fixed 2026-12-01: 0/10^6 mismatches; min idiom added); no replay cases to compare |
| F4 | How many functions fall into typed, order-preserving AST clone classes? | >= 10% in classes of 2+; 30 sampled pairs identical after renaming | - | **pass on the raw count**: 16.3% (822 duplicates of 5,965); only 7.6-8.2% without trivial bodies (481 empty init_constant_state); 30/30 pairs correct (feasibility/f4/REPORT.md) |
| F5 (compile half) | | | | **614/614 restored bodies compile**; 429/441 identical to independent translations; replay half not run |
| F5 | Does a verified body, renamed, work for the rest of its class? | >= 90% compile; all with cases pass replay | F4, replay validated |
| F6 | What share of statement nodes do the top 100/1k/10k typed idioms cover? | top 1k cover >= 30% | - | **pass**: depth 2 68% in-sample / 58% held out, depth 3 46% / 34%. Rule-only functions are only 1-5% (feasibility/f6/REPORT.md) |
| F7 | Do functions built only from the top 50 idioms translate by rules alone? | compile and replay rate >= the LLM's | F6, replay validated |

Order: F4 and F6 (decide the clone and rule ideas), F1, then F2/F3, then F5/F7.

Order: A1 to A5 first (without a sound gate no number means anything), then H3 (free), H1/H2/H5
(cheap A/Bs), H4 (free, GPU), H7, H6, H8.
