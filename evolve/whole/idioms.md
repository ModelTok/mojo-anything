Mojo 1.2 idioms, each verified by a probe build (evolve/whole/probe/):
- Mutable untracked pointer to x, even through a read-only `self`:
  `Pointer(to=x).unsafe_mut_cast[True]().unsafe_origin_cast[MutUntrackedOrigin]()` (probe/mutcast.mojo).
- A nullable C++ pointer `T*` is `Optional[Pointer[T, MutUntrackedOrigin]]`; null is `None`; `p.value()[]` derefs.
- An alias to an object inside state: `ref d = state.dataX.value()[]` (probe/alias.mojo).
- An object inside state used while state is also passed mutably: take an untracked pointer to it first,
  `var obj = Pointer(to=...).unsafe_origin_cast[MutUntrackedOrigin]()`, then `obj[].f(state)` (probe/alias.mojo).
- Copy a List: `.copy()`; loop over a List by index, `for i in range(len(xs)):` then `ref e = xs[i]`: `for e in xs` and even `for ref e in xs` fail at instantiation ("List iteration requires the element to be `Copyable`") when the element holds a unique_ptr, and `mojo package` does not catch it (8 bodies dropped by elab.py, 2026-11-30).
- Element types of ObjexxFCL arrays and of generic containers: `T: ElementType` (from .TypeTraits;
  = Copyable & Defaultable & Deinitable). A generic struct holding `List[T]` needs that bound, not AnyType.
- `x = y` on an ObjexxFCL value rebuilds x; C++ `a = b` is `a.__assign__(b)`.
- Raise a value returned by a call: bind it first (`var e = f(...)`, then `raise e^`).
- Float literals are folded exactly: write `Float64(0.1)` so each literal is rounded as C++ rounds it.
- `min(a, b)` and `max(a, b)` (ObjexxFCL) are `a < b ? a : b` and `a < b ? b : a`: write `a if a < b else b`
  and `b if a < b else a`, operands in the C++ order, so a NaN picks the same side as in C++. Mojo's
  `min`/`max` and a reordered `if` do not (F3: VB_SLAT_RADIUS_RATIO kept a NaN where C++ gives W/2.001).
