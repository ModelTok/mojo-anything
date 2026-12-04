# Swarm transpilation harness: one week to the best harness

Date: 2026-11-30. Builds on `2026-11-29-energyplus-swarm-benchmark-design.md` (the swarm
benchmark: slices, recorder, judge, `swarm.py`, `search.py --swarm`), whose milestone 1 is done.

## Intent

EnergyPlus is to be translated to Mojo by a swarm of cheap translator agents, the way a
1,000-page book would be cut up, handed to thousands of translators and stitched back. This week
builds and proves the harness that does the cutting, translating, checking and stitching. The
translation of the whole book is a later project; this week ends with the harness measured and
proved on one real piece of the book.

## Stage one of the translation (what the harness must serve)

These were decided by the owner on 2026-11-30 and bind every choice below.

- **The book** is everything that any program built from the EnergyPlus repository links, with
  every build option on (`BUILD_TESTING`, `BUILD_FORTRAN`, `LINK_WITH_PYTHON`), measured from the
  link map, not from folders: EnergyPlus's C++, its Fortran helper programs, its unit tests with
  gtest/gmock, the linked third-party libraries (ObjexxFCL, SQLite, kiva and eigen,
  Windows-CalcEngine, DElight, ssc, libtk205, btwxt, re2, Expat, minizip, BCVTB, FMI import), and
  glibc 2.39's libm.
- **Pure Mojo.** Not translated: the operating system (reached through Mojo's standard library),
  the C++ and Fortran language runtimes (replaced by Mojo's standard library; Fortran's formatted
  output must still match byte for byte), and CPython (reached through Mojo's Python interop, which
  embeds CPython; users' Python plugins run there). EnergyPlus's own plugin code is translated.
- **Faithful first.** Everything is translated, nothing is pruned or improved; refactoring is a
  later stage with the first Mojo version as its reference.
- **Done** means: everything translated, stitched and compiling; no class, struct, method or
  function that the original lacks (a checker compares Mojo definitions with the C++/Fortran
  symbols; compiler-generated members, template instantiations, overloads and lambdas map to
  original entities and are allowed; agents may not invent helpers); and bit-exact everywhere:
  every recorded function case, every example file's outputs byte for byte with the clock passed
  in, and the translated test suite giving the same result per test.

## Goals of this week

1. A benchmark that resembles the book, with a held-out part.
2. The harness design that maximises bit-exact functions per dollar on it, chosen by experiment.
3. Its settings tuned by search.
4. A held-out score and a proof run on a real piece of the book, with a measured cost estimate
   for all of stage one.

## Non-goals

- Finishing the whole book this week. Its translation is paid for from the $100 reserve, but it
  is checked bit-exact only as far as recordings exist, and the whole-codebase recorder is weeks
  of work; this week automates only what new slices need. Translation of the rest may start
  after day 7 in wave order, each wave gated on compiling and on the structure checker, with
  bit-exact checks added as recordings arrive.
- Expensive models. The owner judges them a waste on current results; the harness is improved
  through tools and context instead. One exception: a probe under $1 on functions no cheap setup
  ever passes, to tell "hard for any model" from "hard because of the harness".
- Performance of the translated Mojo.

## Anti-goals (a failure even if the numbers look good)

- Scores that pass by tolerance, by judge leniency, or by recorded cases the port never had to
  meet. Bit-exact is the bar; any relaxation is reported as such, never folded into a score.
- A harness tuned to the three existing slices or to the held-out set.
- A translation that adds structure the original lacks.
- Unmeasured claims: every number says what was run, on what, and what it cost.

## Constraints

- **Money:** $150 on OpenRouter for the harness and the translation together (owner,
  2026-11-30): about $30 for harness work (baselines ~$3, experiments ~$17, search ~$7, held-out
  scoring ~$3), about $20 for the day-7 proof run, and about $100 kept for translating the rest
  of the book. The $100 is spent only once the day-7 measured cost per bit-exact function says the
  book fits in it; otherwise the doc's estimate goes back to the owner first. Spend is logged per
  run; a run is refused if its estimate would pass what is left of its part.
- **Models:** cheap OpenRouter models (DeepSeek v4.1 Flash, MiniMax m3.1 Flash, others under about
  $1 per million output tokens) and local models on the owner's GPU and CPU. Runs whose results
  are compared go at temperature 0 and seed 0 (the owner's rule); a model that does not accept
  temperature is not used.
- **Time:** one week, 2026-11-30 to 2026-12-07.
- **Machine:** WSL Ubuntu 24.04 for Mojo 1.2, recording and judging; the transpilers repo is
  read-only; installs (gfortran, Python dev headers, local model weights) are announced before
  they run.
- **Git:** work on a branch in the WSL clone, committed there; nothing is pushed or merged
  without the owner.
- Floats compare exactly; Mojo 1.2 and EmberJson 0.5.0 as pinned; recording with g++ 13,
  `-O1 -ffp-contract=off`, glibc 2.39.

## Approaches

The cutting-and-stitching order was weighed in conversation:

- **A. All at once** (today's `swarm.py`): every function to its own translator at once, with the
  contract; stitch, then repair. Fastest; errors in shared APIs spread, and repairs have barely
  helped in gens 1-3.
- **B. Waves up the call graph:** wave 0 is the glossary (ObjexxFCL, libm, core types); each later
  wave holds functions whose callees are all translated and verified; call cycles go as one
  chunk; each translator sees its callees' real Mojo. Errors stop at their wave; wall-clock grows
  with call-graph depth.
- **C. One translator per source file:** fewest seams, but files of tens of thousands of lines
  exceed every model's output, so they must be split anyway.

The owner handed the choice over; **B is the working pick**, and the week tests it against A
rather than assuming it. Independently of the order, the week tests whether a translator agent
that compiles its chunk and runs its recorded cases itself (tool use) beats one-shot writing
plus repair rounds; gens 1-3 suggest repairs fail because Mojo's build errors do not name causes.

## The plan of the week

- **Days 1-2: benchmark.** Grow from 3 slices to about 12 covering the book's kinds of code:
  ObjexxFCL `Array1D`/`Array2D`; glibc 2.39 `pow` and `exp`; an HVAC function on SolveRoot; one
  centred on `EnergyPlusData` state; a SQLite routine; a gtest unit test; a call cycle; plus the
  existing three. Four are held out (idf_parser among them) and scored only on day 7. Automate the
  per-slice hand work (type encoders, output parameters, state fields) as far as these slices
  need. Each slice has hand-written reference ports passing 100% isolated and glued, as now.
- **Day 2: diagnosis.** Read every extended_hi failure of gens 1-3 (9-12 of 15 fail in every
  setup) and sort it: exact float, glossary/API misuse, logic, harness fault.
- **Days 3-5: architecture experiments** on the training slices, each against the gen 1-3
  baseline (best: 19/32 functions glued, $0.0077 per 1k correct tokens): translator with build-
  and-test tools; B against A; a glossary pack refined from real errors (GEPA); local GPU models
  as a free drafting tier with cheap OpenRouter models on failures. Each experiment states its
  hypothesis and stopping rule before it spends.
- **Day 6: search.** Optuna over the winning design's settings.
- **Day 7: held-out score and proof run.** The best design on the held-out slices once; then,
  from the $30 reserve, the glossary and one complete EnergyPlus module translated, stitched and
  checked bit-exact; a measured per-function cost and an estimate for all of stage one.

## Measures

Per setup: functions bit-exact glued (primary), cases passed, USD per bit-exact function and per
1k correct tokens, wall-clock, and failures by cause. A setup's score is reported with the slices
and model it ran on, and any non-repeatable component (local sampling, providers) is run twice.

## Calls made for the owner (2026-11-30; the owner handed these over)

- **Proof module.** A module the slice recorder can record with replay stubs for what it calls
  outside itself: Psychrometrics, or one as self-contained (the builder picks and says why). It is
  checked bit-exact per function on recorded cases. Example-file outputs and the test suite are
  stage one's finish line, not this week's, since they need the whole program to run in Mojo.
- **Visible and hidden cases.** Translators that build and run their own work see a visible part
  of each function's cases (about half, rarest outcome classes split evenly); every score counts
  all cases, and visible and hidden pass rates are reported apart. A port that passes visible
  cases and fails hidden ones has special-cased the answers and fails.
- **Wave 0 is swarm work.** ObjexxFCL, the libm functions and the core types are translated by
  the swarm, their cost counted and reported separately. In the A-against-B experiments both
  arms use the same glossary, so B gets no free advantage; the reference ports stay as the
  judge's stand-ins only.
- **The structure checker reports during the experiments and gates from day 7.** It ignores the
  judge's scaffolding (drivers, replay stubs, blob modules, encoders). The gen 1-3 baseline stays
  comparable, and the checker's count is reported next to every score.
- **Spend is governed by the caps, not by a confirmation per run.** The owner set the $150 and the
  split; the spend log (per run, per part, what is left) is reported at the end of each day, and a
  run is refused at its part's cap. The owner can stop the week at any time.

## Left to the builder

Which slices exactly (within the kinds above), which local models (sized to the GPU), the
tool-use protocol for translator agents, how wave scheduling handles a failed callee, and the
symbol checker's design. Each such choice is recorded as a ruling with what it costs if wrong.
