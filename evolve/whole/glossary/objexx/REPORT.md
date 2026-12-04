# ObjexxFCL in Mojo (glossary/objexx): state on 2026-11-30

This module was ported by a Claude agent before the owner's ruling. From then on, code translation goes through OpenRouter models only, and Claude builds the harness. The agent was stopped. What it left is below.

## Files in objexx/ (all build with `--Werror --fp-mode contract=off`)

| File | C++ source | Tests |
|---|---|---|
| Omit, InitializerSentinel, ProxySentinel | Omit.hh, sentinels | used throughout |
| Index, IndexRange | Index.hh, IndexRange.hh/.cc | 10/10 |
| BArray, Array, Array1/2/3 (traits) | BArray.hh, Array.hh, Array1/2/3.hh | used throughout |
| TypeTraits, AlignedAllocator | TypeTraits.hh, AlignedAllocator.hh | used throughout |
| Array1D (with Array<T> and Array1 merged in) | Array1D.hh | 48/48 |
| Array2D | Array2D.hh | smoke test only; its 30 unit tests are not ported |
| Array3D (generated from Array2D by `diff/gen3d.py`) | Array3D.hh | 7 + 6 |
| Fmath | Fmath.hh | 11/11 |
| Optional | Optional.hh | 15/15 |
| char_functions, string_functions | char/string.functions | 3/3, 8/8 |
| member_functions, random, time | | 6 + 2 + 1 |
| Array_functions (subset: allocated, all_, any_, count, abs_, sign, lbound, ubound, size, isize, pack, sum, maxval) | Array.functions.hh | used by tests |

All 7 suites pass: 117/117 tests, 1,097 checks. `objexx/__init__.mojo` is empty. There is no C++ differential driver yet.

## Conventions (every new file and every body that uses ObjexxFCL)

- **Indexing:**
  - C++ `a(i,j,k)` becomes `a[i, j, k]`.
  - The C++ linear index `a[k]` becomes `a[linear=k]`.
  - Storage is row-major, and Array1D's lower bound defaults to 1.
  - Index arguments and l/u/isize are `Int`; size() and capacity() are `UInt64`.
- **Assignment:**
  - Mojo's `x = y` destroys and rebuilds `x`. It never calls `__assign__`.
  - Write every C++ `a = b` on an ObjexxFCL type as `a.__assign__(b)`, or `a.__assign__(b^)` for a move.
  - Optional depends on this: `o = Int32(42)` compiles but does the wrong thing.
- **Copies and temporaries:**
  - A C++ copy constructor is `x.copy()`.
  - A mutating method can't be called on a temporary; name it first.
- **Optional:**
  - A `mut` argument is pointed at; a temporary or read-only value is copied.
  - Keep a passed variable alive after the call (`_ = x`).
- **Aliasing:** `A.push_back(A[1])` is refused by Mojo. Copy the element into a variable first.
- **Names:**
  - C++ names are kept, with `ObjexxFCL__Optional` and `ObjexxFCL__Array`.
  - Names that collide with Mojo built-ins get a trailing `_`: min_, max_, abs_, len_, index_, all_, any_, swap_.
  - Private members get a leading `_`.
- **Types:**
  - double→Float64, int→Int32, bool→Bool, char→Int8, size_t→UInt64, std::string→String.
  - initializer_list→List, std::array→`Array[T, n]`.
  - Function arguments become compile-time parameters.
- **Fmath:**
  - min/max follow the C++ ternaries, NaN order included.
  - abs_ keeps -0.0.
  - nint, CEILING and float-to-int casts copy x86 `cvttsd2si`.
  - mod on doubles uses libc fmod.
- **random:** reproduces libstdc++ 13's minstd_rand0, seed_seq and generate_canonical bit for bit.

## Still to port (counts of uses in EnergyPlus, from diff/usage.sh)

1. The rest of Array.functions.hh. Hits on min (1,228), max (2,113) and abs (2,208) are partly array calls; sum has 80, plus pack and count.
2. The Array2D unit tests (Array2D has 651 uses).
3. gio / stream I/O: about 100 uses.
4. EPVector: 410 uses. It is EnergyPlus's own type and is handled with the skeleton.
5. Array4D: 1 use.

## Check commands (from objexx/)

- Build: `./mojo.sh build --Werror --fp-mode contract=off -I . -I tests <file> -o build/x`
- Tests: `bash tests/run.sh [test_name...]`
- Diff against C++ (to build):
  - Compile with `g++-13 -O3 -ffp-contract=off -DOBJEXXFCL_ALIGN=64 -DNDEBUG -std=c++20 -I ~/github/EnergyPlus/third_party/ObjexxFCL/src`.
  - Link `string.functions.cc`, `IndexRange.cc` and `random.cc`.
  - Print floats as `%a` on both sides and diff the outputs whole.
- After changing Array2D, run `python3 diff/gen3d.py objexx/Array2D.mojo objexx/Array3D.mojo`.
