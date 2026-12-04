# EnergyPlus recorder: decisions

The instrumented EnergyPlus build that writes the per-function cases of `../RECORDING.md`. Nothing
here is committed; `~/github/EnergyPlus` is only read.

## Pipeline

    uv run --no-project --with libclang==18.1.1 python evolve/whole/recorder/bodies.py   # ~4 min
    python3 evolve/whole/recorder/gen.py          # writes ~/github/ep-rec/tree (+ generated units)
    bash evolve/whole/recorder/build.sh           # ~/github/ep-rec/build, target energyplus, -j16
    python3 evolve/whole/recorder/autofix.py      # only after a failed build: errors -> overrides.json, then gen + build again
    python3 evolve/whole/recorder/runs.py         # run the inputs, check, write .build/rec/cases + summary.json

(all from `~/github/mojo-anything` inside WSL; `run.sh` puts uv on PATH.)

- `bodies.py`: libclang over every `src/EnergyPlus` unit of `build-full/compile_commands.json`;
  byte offsets of the `{`/`}` of every skeleton function body (the type model has lines only),
  the parameter names of the definition, result type, owner class.
- `~/github/ep-rec/orig`: `git archive HEAD` of EnergyPlus a772faae (pristine). `tree` is
  `cp -al orig`; gen.py replaces files (write to a temp file + rename), so links into `orig` are
  never written through. Rewrites always start from `orig`, so gen.py is idempotent and only
  files whose text changed are touched (ninja rebuilds only those).
- Build: same configure as `ep-full/configure.sh` (Release, `-O3`, `-ffp-contract=off` from the
  project, g++ 13) except `BUILD_TESTING=OFF` (energyplus_tests not built: it doubles the build and
  is not needed for the oracle) and `CMAKE_VERSION_BUILD=a772faae4d` (the export has no `.git`, and
  the version string is in the outputs). `-Werror` is removed in the copy: the inserted code and
  the generated units are not warning-clean, and warnings do not change code generation.

## Instrumentation

Each instrumented body `{ BODY }` becomes, on the same lines (no newline is inserted, so
`__LINE__` and every line number stay as in the original):

    void:      { ::rec::Guard __rg(N); if (__rg.hit) __rg.begin(this|nullptr, {ad(p0), ...}); try { BODY } catch (...) { __rg.raise(); throw; } }
    non-void:  { ...same...; try { return __rg.ret([&]() -> R { BODY } ()); } catch (...) { __rg.raise(); throw; } }

- The result is captured by running the body in an immediately called lambda whose return type
  is the function's (canonical spelling). `ret` takes the prvalue by reference, encodes it when
  the call is sampled and moves it out: one extra move of the result, no copy, works for
  move-only results. Functions whose body names `__func__`/`__FUNCTION__` keep the void form
  (the lambda would change the name they print) and record `ret` as
  `{"$opaque": "result not captured"}`; so do the few whose result type cannot be spelled.
- Exceptions: `raised` is `"<demangled type>: <what()>"`, taken in the catch block; the
  exception is rethrown unchanged.
- Not instrumented: constexpr functions (a Guard is not a literal type), C variadics, function
  try blocks, members of class templates, and skeleton functions without a body (pure virtual,
  declared only): see `.build/rec/gen_stats.json` and `overrides.json` (`skip`).
- `rec_guard.hh` is force-included (`-include`) in every C++ unit instead of an `#include`
  line, again to keep line numbers. It declares only the counters and four functions.

## Sampling

Per function and run: calls 1-8, then calls 16, 32, 64, ... (powers of two), at most 32
records. Deterministic (depends only on the call count), spreads samples log-uniformly over the
run, needs no buffering (a true reservoir would hold up to 32 records x 4 MB per function until
exit). An unsampled call costs `++g_seq; ++g_cnt[id]` and a compare. Calls made while the
recorder encodes are not counted (`g_busy`). `seq` is the global count of instrumented calls
at entry, so it is identical between runs of the same input.

## Encoding

- Generated: `enc_rec(W&, const X&)` for every non-template struct/class declared in an
  `src/EnergyPlus` header (1,293), fields in declaration order, base-class fields first (accessed
  through a C cast, so private bases work). The generated units compile with
  `-fno-access-control` (private fields) and `-O1` (they do no arithmetic on EnergyPlus values).
- Everything else is the template `rec::enc` in `rt/rec_enc.hh`, which follows RECORDING.md
  "Values". Choices the spec leaves open: `std::pair`/`std::tuple` -> JSON array;
  `std::filesystem::path` -> its string; `std::atomic` -> the value; `char[N]` -> string up to
  the first NUL; `ObjexxFCL::Optional` -> null or the value; `unique_ptr` to an incomplete or
  abstract type without an encoder, `std::function`, `std::variant`, `std::weak_ptr`,
  `nlohmann::json`, function pointers, third-party records -> `{"$opaque": type}`.
- Records of types declared in a `.cc` file (anonymous namespaces, local classes) cannot be named
  in the generated units: `this` or parameters of such types are `{"$opaque": type}`.
- Floats: `%.17g`; a float is widened to double (exact) and printed the same way.
- Raw pointers other than `char*`: `{"$ptr": null}`, else, when the pointee is a record that a
  module state container holds (`std::vector`, `EPVector` or `Array1D` of `P`, `P*`,
  `unique_ptr<P>`/`shared_ptr<P>`), `{"$ptr": "<container key>[<i>]"}` with `i` the element's
  0-based position in that container's JSON array (so `curves[0]` is ObjexxFCL index 1). The
  owning container, or the one of the type's own module (`ScheduleManagerData::schedules` for
  `Sched::Schedule*`), is searched first; a pointer found in none is `{"$ptr": "opaque"}`.
  Pointers to a derived type held in a container of base pointers are not matched.
- A state container that owns its objects through raw pointers (the first-ranked container of
  a pointee type, e.g. `ScheduleManagerData::schedules`, `CurveManagerData::curves`,
  `OutputProcessorData::outVars`) is written with the objects themselves, not pointers to
  itself; `$ptr` paths refer to those positions.
- Polymorphic objects (behind `unique_ptr`, an owning pointer container, `this`, a reference
  parameter or a result): the dynamic type's fields are written, and when it is a derived
  record, `"$type": "<C++ name>"` is the object's first key. Now in RECORDING.md.
- Fields of unnamed structs (`struct { ... } Sol;`) are written inline as objects.
- Unnamed parameters: `{"$opaque": "unnamed parameter"}`.
- State: keys `<struct>::<field>` for the transitive closure of `state_fields` over `calls` in
  `evolve/chunks/energyplus.json` (Tarjan SCC, union bottom-up), restricted to fields that exist
  in the module data struct held by `EnergyPlusData` (pointer-only touches such as
  `EnergyPlusData::dataGlobal` are dropped). Keys are sorted. Skeleton functions are matched to
  chunks by qualified name (overloads share a closure). Excluded from every closure
  (`EXCLUDE_KEYS` in gen.py): `PsychrometricCacheData::cached_Twb` and `cached_Psat`, pure memo
  caches (each entry is computed from the grid-rounded key, so a hit equals recomputing). Kept,
  because a hit returns the result for the first exact input of the bin and so changes results:
  `PsychrometricCacheData::cached_Tsat`, `cached_Tsat_HPb`, `FluidData::cached_t_sh`. The `EnergyPlusData` is the function's
  own `state` parameter, else the last one a sampled call passed.
- too_big: a record is encoded within a 16 MB budget (4 MB in RECORDING.md at first; raised by the owner); when a part crosses it, the walk stops and
  the record is written as `{"f", "run", "seq", "too_big": N}`. N is the bytes counted when the
  walk stopped, a lower bound of the full size (walking the whole psychrometric cache to count
  exact sizes made 1ZoneUncontrolled take 175 s instead of 3 s). `run` is kept in too_big lines
  too, since a case file mixes runs.
- `rec_error` lines (an encoder threw) are possible; none so far.

## Runs

- Inputs: copies of testfiles IDFs with weather-file run periods off and sizing periods on
  (design days only), Chicago O'Hare TMY3 weather. Every run (plain and instrumented) runs under
  libfaketime with the clock frozen at 2026-01-01 00:00:00 (`apt install faketime`), so outputs
  and recorded state (`VerStringVar` holds the run date) carry no wall-clock time and can be
  compared byte for byte without masking.
- Checks in `runs.py`: every `eplus*` output of the instrumented run equals the plain build's
  byte for byte; recording twice gives identical `rec.jsonl`. Every run writes into the same
  `<input>/out` folder, renamed afterwards (paths are in the records and outputs).
- Memory EnergyPlus never initialises is read by the encoders (Array1D allocated without
  values, output arguments declared without a value, struct members without initialisers). Left
  alone it held leftovers that differed between runs (heap pointers, libfaketime's real clock on
  the stack). So the recording runs get `MALLOC_PERTURB_=255` (glibc fills each allocation with
  0x00), `setarch -R` (no address randomisation), and the instrumented build is compiled with
  `-ftrivial-auto-var-init=zero` (locals without an initialiser start at zero). Such values are
  therefore recorded as 0. The plain run keeps none of this; its outputs still match the
  recording run's byte for byte, which also shows EnergyPlus does not depend on those values for
  these inputs.

## Results (last complete run: 4 MB limit, psych caches included, before $type/owned containers)

4 inputs (1ZoneUncontrolled, 1ZoneEvapCooler, 5ZoneAirCooled, PlantLoopHeatPump_EIR_WaterSource),
design days. Every eplus* output identical to the plain build's byte for byte (17/14/16/11 files);
records identical between two recordings for every input. 6,106 of 6,673 skeleton functions
instrumented; 2,146 with cases, 1,851 with at least one full case; 41,346 records, 8,886 too_big;
6.6 GB. Run time: recording 107-255 s vs 0.4-7.9 s plain; recording off, 5ZoneAirCooled 8.4 s vs
7.2 s (+17 %). Never reached by these inputs: 3,960 instrumented functions (coverage.json).

## State at hand-off and left

- A rerun with LIMIT 16 MB and EXCLUDE_KEYS filled the WSL VM (33.7 GB) at about 17:15 and WSL
  stopped answering; a Mojo build was running at the same time. Not restarted (owner decides).
  `.build/rec/runs/` was cleared by that rerun; `.build/rec/cases/` is from mixed binaries.
- Since then, not built or run: rec_rt.cc writes before-parts over 256 KB to a temp file while
  the call runs (memory per open frame stays small); runs.py splits cases by streaming, compares
  recordings with filecmp, and caps each recording at 16 GB of address space.
- Re-run: gen.py, build.sh, runs.py, coverage.py (see Pipeline).
- Left: `$ptr` to derived types in base-pointer containers stays "opaque"; class-template records
  (BlindTraAbsRef<N>) are opaque; energyplus_tests not built; more inputs for coverage.
