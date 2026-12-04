# libm.mojo: glibc 2.39 libm in pure Mojo, bit-exact

A port of the 33 libm entry points EnergyPlus imports. It was checked bit for bit against the libm this machine runs:
- Ubuntu 24.04, `libc6` 2.39-0ubuntu8.12, x86-64;
- `fma`, `avx2` and `sse4_1` on all 24 CPUs;
- Mojo 1.2.0, built with `mojo build --Werror --fp-mode contract=off`.

**Result: 0 mismatches in every function, 4,484,989,554 inputs in all.**
- `bash build.sh` rebuilds and reruns everything; `bash build.sh exp pow` runs a subset.
- The last full run is in `results.txt` and took 60 s.

## Files

| File | What it is |
|---|---|
| `libm.mojo` | The port. Pure Mojo, with no `external_call` and no C. Public names are glibc's (`sin`, `pow`, ...), and helpers keep glibc's internal names (`__ieee754_exp`, `__branred`, `log_inline`, `do_sin`, ...). |
| `tables.mojo` | The tables, written as bit patterns by `gen_tables.py`: `__exp_data`, `__log_data`, `__pow_log_data`, `__sincostab`, `toverp`, `xfg`, `cij`, `asncs`, `inroot`, `powtwo`. |
| `gen_tables.py` | Reads each table from the object GCC compiled from glibc's own source with glibc's flags. |
| `glibc_cc.sh` | Compiles one glibc source with glibc's flags. Its output includes GCC's final GIMPLE, where the `.FMA` calls show where `libm.mojo` puts its `_fma` calls. `show_gimple.sh` prints a dump compactly. |
| `exports.mojo` | Test-only C exports `mojo_<name>`. |
| `test_libm.c` | The oracle driver. It compares the port with the system libm through function pointers. It is built with `-O1 -fno-builtin -ffp-contract=off`. |
| `build.sh` | Builds and runs the comparison, and refuses a library that imports any libm symbol. |
| `negative_control.sh` | Builds a copy with every `_fma` unfused. That copy gives 7,084,106 mismatches over 93.7M inputs, so the harness does catch a wrong fusion decision. |

## Source and the variant that runs here

The sources are upstream glibc tag `glibc-2.39`. No Ubuntu patch touches `sysdeps/ieee754`, `math/` or `sysdeps/x86_64/fpu`.

x86-64 selects most of these functions at load time through ifunc, and with FMA and AVX2 present it picks the `*_fma` variants. Those variants are the same C compiled with `-mfma -mavx2`.

The fused operations were read from GIMPLE dumps of exactly those files. They were then cross-checked against the disassembly of the system `__exp_fma`.

Functions that run on the baseline build:
- erf, erfc and tanh are baseline but call the fused exp and expm1;
- log10 is baseline but calls the fused log;
- `__branred` is baseline.

The rest of the selection:
- floor and ceil run as `roundsd` (SSE4.1); the generic C gives the same bits for every input.
- `fma` is a single `vfmadd213sd`.

**Wrappers.** Six functions keep the SVID-compat wrappers on x86-64: acos, asin, atan2, log10, remainder and sqrt. Their domain errors are reproduced:
- `acos`, `asin` and `log10` of an out-of-domain x give `NAN`;
- `log10(±0)` gives -inf;
- sqrt of a negative, `remainder(x,0)` and `remainder(inf,y)` give `0.0/0.0` (0xfff8000000000000).

## Tests

Every function gets four kinds of input:
- common edges: ±0, subnormals, DBL_MAX, ±inf, NaNs with payloads, every power of two, small integers and halves;
- the neighbours of each edge;
- per-function branch thresholds;
- at least 1M random inputs per domain. The domains are:
  - log-uniform over the whole range;
  - -100..1000;
  - near 1 for log;
  - k·pi/2 ± 8 ulp for k up to 10^12;
  - huge arguments for `__branred`;
  - integer and half-integer y for pow;
  - random bit patterns.

Two-argument functions also get edge cross products. frexpf was tested on every float (4,294,967,296 values).

## NaN priority (measured on the system libm)

- `nextafter(NaN, NaN)` and `remainder(NaN, NaN)` return the second NaN.
- `fmod` and `pow` return the first.
- `fma` returns the first NaN in the order y, x, z.

The port tests for NaNs explicitly in these places.

## frexpl

Mojo has no 80-bit float. `frexpl` therefore works on the x87 bits (`LongDouble`: sign and exponent plus a 64-bit significand), including pseudo-NaN, pseudo-infinity, unnormals and pseudo-denormals.

## Limits

- errno and the FP exception flags are not modelled.
- Round-to-nearest is assumed.
- The port matches this CPU's ifunc choice (FMA and AVX2, x86-64-v3 or later). On a CPU without FMA, glibc runs the `*_sse2` variants and this port would no longer match.
- Two- and three-argument functions are not tested exhaustively. In particular, pow near ±1024/1075 is covered by input domains, not by an exhaustive search.
- The EnergyPlus binaries are assumed to link the default symbol versions: `exp`/`log`/`pow@GLIBC_2.29` and `fmod@GLIBC_2.38`.

## Environment

- `bison` was installed.
- The glibc trees `/tmp/glibc-git`, `/tmp/glibc-build` and `/tmp/glibc-dumps` were kept (427 MB).
- Nothing was committed.

## Bound into the skeleton (2026-11-30)

`skeleton.py --build` copies `libm.mojo` and `tables.mojo` into the package. The prelude wraps the port as `libm_<f>`. `fill.py` no longer adds placeholder stubs.

The rebuilt skeleton has 0 errors, and pilot60b's 54 accepted bodies still compile against the real port.
