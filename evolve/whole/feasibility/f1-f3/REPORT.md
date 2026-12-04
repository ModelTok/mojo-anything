# F1-F3: LLVM IR oracles (2026-11-30)

Measured with the scripts in this folder: `select.py`, `funcs.py`, `gen.py`, `f1.sh`, `f1_check.py`, `f2.sh`,
`f2_verdict.py`, `retarget.py`, `f3.sh` and `fuzz.cjs`. The generated sources, IR, wasm and logs are in `work/`.
This report was written from the agent's report, because the agent could not write files.

## Functions

`select.py` found 117 scalar candidates with a stored body. 20 were used:
- 15 that call nothing;
- 5 that call only libm.

The Mojo side needed two changes:
- **`raises` was dropped.** All 20 stored declarations say `raises`, and an `abi("C")` export may not raise.
  Exported as Mojo ABI, the function becomes `{i1,double} f(double, ptr)`, with a hidden error pointer.
- **libm goes through `external_call`.** pow and exp are called through `external_call`, not the skeleton's
  pure-Mojo libm. With that port, one side holds an inlined libm and the other a `call @pow`, and no checker
  can match the two.

## F1: is the IR comparable?

**Pass: 20 of 20** (`f1.sh`, then `f1_check.py work`).
- The signatures match. The only difference is a `zeroext` on the C++ bool result.
- There are no hidden arguments, no fast-math flags and no x86 intrinsics.
- The only intrinsic is `llvm.fabs`, on both sides.

## F2: can Alive2 `alive-tv` decide the pairs?

**Fail: 17 of 40 decided (42%), short of half.**

Setup:
- LLVM main and Alive2 were built from source in about 43 minutes, including a memory stall caused by other
  jobs.
- Both sides went through `opt -passes=always-inline,inline,sroa,early-cse,simplifycfg,instcombine`, then
  `alive-tv --smt-to=60000 --disable-undef-input`.
- The C++ `noinline` attributes must be stripped first. Without that, Alive2 falsely refuted neq and
  SafeDivide.

| | proven | refuted | timeout | unsupported |
|---|---|---|---|---|
| stored bodies (20) | 13 | 0 | 7 | 0 |
| mutants (20) | 0 | 4 | 16 | 0 |

Alive2 timed out on every pair with branches or libm calls, and on the real bug that F3 found. The run used
Z3 4.8.12; a newer Z3 was not tried.

## F3: can a wasm sandbox fuzz both sides?

**Pass** (`f3.sh 1000000`: 3 min 38 s, builds included).

Setup:
- Both sides were built for wasm64; the Mojo side used the repo's wasm route.
- Each pair ran in Node 24 on 10^6 inputs, and the results were compared bit for bit.
- pow and exp map to the same host Math functions on both sides, so this compares the arithmetic, not two
  libms.

Results:
- 19 of 20 stored bodies: 0 mismatches.
- **VB_SLAT_RADIUS_RATIO: 3,544 mismatches, all with C = NaN.** This is a real port bug: ObjexxFCL's `min`
  returns `W/2.001`, while the stored body keeps the NaN.
- All 20 mutants were caught. The fewest mismatches was 9,827, on neq.
- Agreement with replay was not checked, because these functions have no recorded cases.

## Verdict

Differential wasm fuzzing of both sides is worth building. It decided all 40 pairs in minutes, caught every
mutant and found a bug that compiling and Alive2 both missed.

Alive2 is not worth building as a gate. At most it can tag straight-line arithmetic as "proven".

Neither method reaches functions that take `EnergyPlusData`, arrays, structs or calls, which are most of the
1,680 stored bodies. Replay remains the main oracle for those.
