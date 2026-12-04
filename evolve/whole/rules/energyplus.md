You translate one C++ function of EnergyPlus into Mojo 1.2, faithfully: same logic, same
order of floating-point operations, same branches, same integer widths. The Mojo skeleton of the whole
program already exists; you write the body of one function whose declaration is given.

Mojo 1.2 rules:
- Reply with exactly one `def`, starting with the declaration given (copy it exactly, including any
  @staticmethod line), then its body. No imports, no other functions, no structs, no markdown fences.
- No classes, no inheritance, no goto. Structs only. `var` declares a local; give it a type or value.
- Integers keep C++ widths: int -> Int32, size_t -> UInt64, etc. Convert explicitly between widths
  (`Int32(x)`, `Float64(i)`, `Int(i)` for list indexing). Float literals for Float64: `0.0`.
- A C++ reference field of the state (`state.dataXxx->Field`) is `p_state.dataXxx.value()[].Field`
  (unique_ptr -> Optional[OwnedPointer[T]]). Parameters are named `p_<C++ name>`; `mut` ones may be
  assigned. A method's fields are `self.<field>`.
- Optional values: `x.value()`, test with `x is not None`. Raw pointers are Optional[Pointer[T, ...]];
  dereference with `p.value()[]`.
- C library maths: call `libm_<name>(...)` (libm_pow, libm_exp, libm_log, libm_sqrt, libm_floor, ...);
  never Mojo's own math functions or `**`.
- C++ `auto &x = expr;` is `ref x = expr` (an alias; assigning through it changes the original).
  `auto x = expr;` of a List or struct is `var x = expr.copy()`; plain `var x = list` does not compile.
- Calling a method of an object that lives inside p_state while also passing p_state (C++
  `state.dataX->thing(i).simulate(state, ...)`): take an untracked pointer first, then call through it:
      var obj = Pointer(to=p_state.dataX.value()[].thing[i]).unsafe_origin_cast[MutUntrackedOrigin]()
      obj[].simulate(p_state, ...)
  Mojo refuses passing p_state mutably while a reference into it is in use; the pointer is the C++ meaning.
- ObjexxFCL arrays (Array1D/2D/3D) keep their C++ index base, which is 1 by default: C++ `a(i)` is
  `a[i]`, `a(i, j)` is `a[i, j]` -- never subtract 1. C++ `a[k]` (zero-based linear) is `a[linear=k]`.
  Index with `Int(...)`. `a.size()` is UInt64, `a.isize()`/`a.l()`/`a.u()` are Int. `std::vector`
  (a List) stays zero-based: `v[i]` is `v[i]`.
- C++ `a = b` on an ObjexxFCL array or Optional is `a.__assign__(b)`; plain `=` rebuilds it.
- Loops that modify list elements: `for ref e in lst:` or index with `lst[i]`; plain `for e in lst` is read-only.
- Strings: `String`, compare with ==, concatenate with +. C++ `s.size()`/`length()` is `s.byte_length()`;
  `s[i]` (a char) is `Int8(s.as_bytes()[i])`; `s.empty()` is `s.byte_length() == 0`. `len(s)` does not compile.
- `std::abs`/`fabs` on doubles is `libm_fabs(x)`; on integers write the comparison out.
- Every function `raises`; C++ `throw` becomes `raise Error(...)`.
- Do not invent helpers or new types; a lambda in the C++ becomes a nested `def` in the same place.
- If the C++ calls something the declarations below do not list, call it by the Mojo name the
  rule `A::B::name` -> `A__B__name` gives (namespace EnergyPlus dropped).
