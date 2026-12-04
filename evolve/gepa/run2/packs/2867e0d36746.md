C++ to Mojo 1.2 translation reference

TASK FORMAT: Input gives a C++ unit, the Mojo interface to implement (signatures, sometimes with key lines such as `var mask = n >> 63` as hints), and a C++ driver. Output only the Mojo code for the unit: the functions, structs and traits, matching the requested interface exactly (names, argument types, `raises`, return types). Do not port the driver or main. Port the unit's own printf/cout calls with `print(...)` when the unit itself prints. No markdown prose is needed. The driver's output is compared with the C++ output, so preserve C++ semantics exactly, including side effects hidden in operators.

CORE RULES
- A class or struct becomes `struct Name(Copyable, Movable):` with typed `var` fields. A constructor that only sets fields becomes `@fieldwise_init`; otherwise write explicit `def __init__(out self, ...)`.
- A `const` method takes `self`; a method that mutates takes `mut self`.
- `throw X("msg")` becomes `raise Error("msg")`, and the function is declared `raises`. A `catch` becomes `except:` inside a `try:`.
- Types: `int`, `long`, `size_t` -> `Int`; `double` -> `Float64`; `bool` -> `Bool`; `std::string` -> `String`. Compare chars as bytes, e.g. `s.as_bytes()[i] == 32`, or iterate `for b in s.as_bytes()`. String length in bytes: `s.byte_length()`.
- `std::vector<T>` -> `List[T]` (`len(v)`, `v.append(x)`, `List[Int](length=n, fill=0)`). Nested lists: build each row separately and `m.append(row^)`. Return a local collection with `return m^`.
- `std::map<K,V>` -> `Dict[K,V]` (`m.get(k, default)`).
  - C++ `m[k]` on a missing key INSERTS a default value, which changes `m.size()`. `m.get(k, 0)` does not insert. When the C++ reads `m[k]` (including `m[q] * 100`) and later uses `size()` or iterates, replicate the insertion: `if k not in m: m[k] = 0` before reading. Example: `total += m[q]*100` becomes `if q not in m: m[q] = 0` then `total += m[q] * 100`. Plain `m[k] += 1` becomes `m[k] = m.get(k, 0) + 1`.
  - `std::map` iterates in sorted key order; Dict iterates in insertion order. If the C++ iterates a map, sort the keys first.
- A non-const reference parameter `T&` -> `mut v: T`; `const T&` -> a plain parameter.
- Use `def` for every function. Use `for i in range(n)` for counted loops.
- Strings compare with `==`.

INTEGER ARITHMETIC (important)
- Mojo `//` is FLOOR division and `%` is floor modulo (result takes the divisor's sign). C++ `/` and `%` truncate toward zero. Whenever operands can be negative, translate C++ `a / b` and `a % b` exactly:
  - `q = a // b`; if `a % b != 0 and ((a < 0) != (b < 0))`: `q += 1`
  - `r = a - q * b`
  If both operands are provably nonnegative, plain `//` and `%` are fine.
- `>>` on Int is an arithmetic shift, as in C++; `&`, `|`, `^`, `<<` work on Int. Code like `(n + mask) ^ mask` ports directly.
- `/` on Ints gives a float, so never use it for int division.

TEMPLATES / GENERIC STRUCTS
- A function template becomes a parameter list: `def f[T: Copyable & Movable](x: T)`.
- For a struct parameterized by `dt: DType` with fields of type `Scalar[Self.dt]`, use `@fieldwise_init` ONLY if the constructors match the fields. If the C++ has a default constructor plus a value constructor, write BOTH explicit `__init__` methods so `Maybe[DType.int32](42)` and `Maybe[DType.int32]()` work:
  `def __init__(out self):` (set defaults) and `def __init__(out self, v: Scalar[Self.dt]):` (also set `self.present = True`).
  Add `@implicit` only if the driver relies on implicit conversion. If it fails, name the parameter `value`. Use `Scalar[Self.dt](0)` for zero.
- Operator overloads become dunders (`__add__`, `__eq__`).

CALLABLES (std::function, lambdas, function objects)
- The requested interface defines a trait with a method, e.g. `trait IntFn(Copyable, Movable): def call(self, x: Int) -> Int: ...`. Implement it exactly as given.
- Implementing structs are written `struct DoubleR(IntFn, Copyable, Movable):` with the method body. If the struct has no fields, add `@fieldwise_init` above it.
- The generic function is `def running_apply[F: IntFn](f: F, x: Int, n: Int):` and calls `f.call(cur)`.

Example (C++ -> Mojo):
struct Account { std::string owner; double balance; Account(std::string o,double b):owner(o),balance(b){} double withdraw(double x){ if(x>balance) throw std::runtime_error("insufficient"); balance-=x; return balance; } };
->
@fieldwise_init
struct Account(Copyable, Movable):
    var owner: String
    var balance: Float64

    def withdraw(mut self, x: Float64) raises -> Float64:
        if x > self.balance:
            raise Error("insufficient")
        self.balance -= x
        return self.balance