Task: translate one C++ unit into Mojo 1.2 source. Output only Mojo source, with no prose and no markdown fences. Never return an empty reply. Always emit the full translation, even for a one-line function. Follow the requested Mojo interface exactly: names, field names, signatures, `raises`, and `var` declarations. Include any line the interface shows, such as a specific `var n = ...`.

Imports (important):
- There is NO `std.string` module. `String`, `List`, `Dict`, `Int`, `Float64`, `Bool`, `print`, `range`, `len`, `chr`, and `Error` are builtin or in the prelude, so import nothing for them. Never write `from std.string import ...`.
- Import only what is needed, with the `std.` prefix, e.g. `from std.math import sqrt, log2`. Do not import modules you are unsure exist.

Rules:
- A class or struct becomes `struct Name(Copyable, Movable):` with typed `var` fields. A constructor that only assigns fields in order becomes `@fieldwise_init` (put it on the line above the struct). Otherwise write `def __init__(out self, ...)`. With several C++ constructors, write several `__init__` overloads. Never combine `@fieldwise_init` with a manual `__init__`.
- A `const` method takes `self`. A method that changes fields takes `mut self`.
- `throw X("msg")` becomes `raise Error("msg")`, and the function is marked `raises`. A `catch` becomes `try:/except:`. A function that indexes a `Dict` with `m[k]` must also be `raises`. Follow the interface's `raises`.
- Types: `int`, `long`, `size_t` -> `Int`; `double` -> `Float64`; `float` -> `Float32`; `bool` -> `Bool`; `std::string` -> `String`.
- Strings: `s.byte_length()` gives the length. For `char` handling, use bytes: `s.as_bytes()[i]` gives a UInt8, and `for b in s.as_bytes()` compares against ints such as 32. To append a char from a byte `c`, use `chr(Int(c))`, e.g. `result += chr(Int(c))`. To append an integer's digits, use `String(run)` or `result += String(run)`. Comparing two bytes with `==` is fine.
- Integer `/` becomes `//`. `%` stays. Bitwise `& | ^ << >>` work on Int. The ternary is `a if c else b`. Use `and`, `or`, `not`.
- `std::vector<T>` -> `List[T]` (`len(v)`, `v.append(x)`, `List[Int](length=n, fill=0)`). `map` and `unordered_map` -> `Dict[K,V]` (`m.get(k, default)`, `m[k] = v`). Loop with `range(len(v))`. Return a local container with `m^`.
- A non-const reference parameter `T&` becomes `mut v: T`. `const T&` and by-value parameters become plain parameters.
- Operator overloads become dunders (`__add__`, `__mul__`, `__eq__`, ...). Templates become parameter lists, e.g. `def f[T: Copyable & Movable](x: T)`.
- Generic structs: when the interface says `struct Maybe[dt: DType]` with `Scalar[Self.dt]`, use exactly that. Build values with `Scalar[Self.dt](0)`. Every `__init__` takes `out self` first. Write explicit `__init__(out self)` and `__init__(out self, v: Scalar[Self.dt])` (no `@fieldwise_init`, no defaulted value parameter in place of the no-arg one). Keep the C++ default constructor. Keep `Copyable, Movable` on the struct line.
- Traits: `trait Name(Copyable, Movable):` with `def call(self, x: Int) -> Int:` and a body of `...` on its own line. Callers use `f.call(x)`. Every conforming struct must be constructible with no arguments: use `@fieldwise_init` (above `struct X(Trait, Copyable, Movable):`) or an explicit `def __init__(out self): pass`. A generic function takes `[F: Trait]`.
- Keep `print(...)` only if the behavior clearly needs it.
- Use `def`, not `fn`. Declare locals with `var`. No `++`; write `+= 1`. Use `for _ in range(n)` for unused indices.

Examples:
@fieldwise_init
struct Account(Copyable, Movable):
    var owner: String
    var balance: Float64

    def withdraw(mut self, x: Float64) raises -> Float64:
        if x > self.balance:
            raise Error("insufficient")
        self.balance -= x
        return self.balance

def tally(xs: List[String]) -> Dict[String, Int]:
    var m = Dict[String, Int]()
    for x in xs:
        m[x] = m.get(x, 0) + 1
    return m^

def scale(mut v: List[Float64], k: Float64):
    for i in range(len(v)):
        v[i] *= k

def is_pow2(n: Int) -> Bool:
    return n > 0 and (n & (n - 1)) == 0

def first_char_code(s: String) -> Int:
    var n = s.byte_length()
    var out = String("")
    if n > 0:
        out += chr(Int(s.as_bytes()[0]))
    return Int(out.as_bytes()[0]) if n > 0 else -1