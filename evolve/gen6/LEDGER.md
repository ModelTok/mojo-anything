# SDD ledger - plan: docs/superpowers/plans/2026-11-26-evolve-language-packs.md
Ruling: no worktree, no commits - evolve/ is untracked and the user asked for no commits - cost if wrong: no git history for this work
Pre-flight: T3 consumes eval_cpp.py (T1) and packs (T2); T4 consumes lang per run (T3); no conflicts found
Task 1: complete (no commits; tests: bash evolve/test_eval_cpp.sh -> 9/9 ok, 34 cases)
Task 1: Ruling: added cases to all three drivers (11, 9, 14 lines) - the frozen tasks had 2 to 4 - cost if wrong: none, same inputs both sides
Task 1: Ruling: numeric lines compare as floats, C++ prints %.17g - Mojo prints 6.0 where printf prints 6 - cost if wrong: a Mojo float print that does not round-trip fails a case (pitfalls.md notes 7 in 20,003)
Task 1: Ruling: levenshtein ref compares bytes (as_bytes) - the frozen 1.0 ref aborts on a non-ASCII byte; C++ compares bytes - cost if wrong: none
Task 2: complete (tests: python3 evolve/check_knowledge.py -> ok from-cpp.md, ok from-rust.md, facts mojo-core.md)
Task 2: Ruling: mojo-core adds two facts the runs taught (byte slicing aborts mid-character; --Werror unused variable) - both observed failures - cost if wrong: about 60 more prompt tokens
Task 2: Ruling: no separate RED run for check_knowledge.py - its first run built real packs - cost if wrong: none, a broken example would show FAIL
Task 3: complete (tests: bash evolve/test_api_run.sh -> 4/4 ok after RED; smoke call on levenshtein cost /bin/bash.0003, judged 0/11 build error)
Task 3: Ruling: base system prompt now says "translate code" not "translate Rust" - it serves both languages - cost if wrong: gen 6 base prompt differs from gens 4-5 by one word
Task 3: Ruling: rust_tokens and efficiency_rust_ported_pct now count all source languages in new runs, with source_* aliases - the chart and Pareto read the old names - cost if wrong: the old key name misleads; collect.py adds source_* for old runs
Task 3: Ruling: teach.md removed; gen 5 runs keep their system text in runs.json - cost if wrong: none
Task 4: complete (tests: collect.py rebuild -> C5 unchanged quality_pass True 11.115, by_lang rust 84/84; smoke by_lang cpp 0/11; chart shows Lang column, no console errors)
Task 5: gen 6 ran, total /bin/bash.1263; A1 A3 A8 pass all 126 cases
Final: reviewer (opus) found 0 critical, 5 important, 7 minor; fixing important 1-5 after gen 6 so all genomes were judged alike
Task 5: complete (gen6/RESULTS.md written; runs.json rebuilt; chart v12)
Final: fixed first_try_build snapshot - test_fixes.sh first_try_build RED->GREEN
Final: fixed repair text reads fails/run_error - test_fixes.sh repair text RED->GREEN
Final: fixed C++ candidate build --fp-mode contract=off - test_fixes.sh RED->GREEN; re-judged 25 gen 6 C++ candidates, 0 changed
Final: fixed stale expected.txt (sha stamp) - test_fixes.sh RED->GREEN
Final: fixed Pareto fronts per unit set - test_fixes.sh RED->GREEN; suites test_eval_cpp 9/9, test_api_run 4/4, test_fixes 5/5
Final: minor (deferred): UTF-8 decode error in judge output reads as a build failure; mojo build has no timeout
Final: minor (deferred): a unit missing from the reply adds no cases to by_lang totals
Final: minor (deferred): reply files not filtered to the group names
Final: minor (deferred): same() treats 0 and -0.0, 1_0 and 10, and 20-digit ints as equal
Final: minor (deferred): by_lang has no per-language tokens or cost
Final: minor (deferred): --dry-run fetches the free OpenRouter model list when the cache is a day old
Final: minor (deferred): budget is checked before a call, so a run can overspend by one call
