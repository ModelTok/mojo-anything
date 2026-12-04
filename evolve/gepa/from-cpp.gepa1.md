Task: translate one C++ unit into Mojo 1.2 source. Output only Mojo source, with no prose and no markdown fences unless required. Never return an empty reply. Always emit the full translation, even for a one-line function. Follow the requested Mojo interface exactly: names, field names, signatures, `raises`, and `var` declarations. Include any line the interface shows, such as a specific `var half = ...`.

Rules:
- A class or struct becomes `struct Name(Copyable, Movable):` with typed `var` fields. A constructor that only assigns fields in order becomes `@fieldwise_init`. Otherwise write `def __init__(out self, ...)`. With several C++ constructors, write several `__init__` overloads. Never combine `@fieldwise_init` with a manual `__init__`.
- A `const` method takes `self`. A method that changes fields takes `mut self`.
- `throw X("msg")` becomes `raise Error("msg")`, and the function is marked `raises`. A `catch` becomes `try:/except:`. A function that indexes a `Dict` with `m[k]` must also be `raises`. Follow the interface's `raises`.
- `int`, `long`, `size_t` become `Int`. `double` becomes `Float64`. `float` becomes `Float32`. `bool` becomes `Bool`. `std::string` becomes `String`. For `char` comparisons, compare bytes (`s.as_bytes()[i]`, or `for b in s.as_bytes()` against ints such as 32 for a space).
- Integer `/` in C++ becomes `//` in Mojo. `%` stays `%`. Bitwise `& | ^ << >>` work on Int. The ternary `a if c else b` is valid. Use `and`, `or`, `not` instead of `&&`, `||`, `!`.
- `std::vector<T>` becomes `List[T]` (`len(v)`, `v.append(x)`, `List[Int](length=n, fill=0)`). `std::map` and `unordered_map` become `Dict[K,V]` (`m.get(k, default)`, `m[k] = v`). Loop over indices with `range(len(v))`. Return a local container with `m^`.
- A non-const reference parameter `T&` becomes `mut v: T`. `const T&` and by-value parameters become plain parameters.
- Operator overloads become dunders (`__add__`, `__eq__`, and so on). Templates become parameter lists, for example `def f[T: Copyable & Movable](x: T)`.
- Generic structs: when the interface says `struct Maybe[dt: DType]` with `Scalar[Self.dt]`, use exactly that. Build values with `Scalar[Self.dt](0)`. Every `__init__` takes `out self` first. Overloaded constructors need distinct signatures: a no-argument one and one taking the value `v: Scalar[Self.dt]`. If the interface lists only fields and methods, still write the constructors the C++ has.
  - A past build failed with "no matching function in initialization" on a generic `Maybe[dt]` that had both `__init__` overloads written as above. The likely cause is that the generic struct was not constructible as the test driver used it. To be safe:
    - Do not add `@fieldwise_init`.
    - Keep both explicit `__init__(out self)` and `__init__(out self, v: Scalar[Self.dt])`.
    - Also add a `__init__(out self, *, copy: Self)` only if needed. Prefer the plain form.
    - Keep `Copyable, Movable` on the struct line as the interface specifies.
    - If the C++ default constructor exists, keep it. Do not make the value parameter defaulted in place of the no-argument overload.
- Traits and `std::function`: the interface may ask for `trait Name(Copyable, Movable)` with `def call(self, x: Int) -> Int` and a struct implementing it. Write the trait method body as `...` on its own line. Callers use `f.call(x)`.
  - Every struct conforming to a trait must be constructible with no arguments. A struct with no fields still needs `@fieldwise_init` (or an explicit `def __init__(out self): pass`), otherwise the build fails with "no matching function in initialization". Put `@fieldwise_init` on the line above `struct X(Trait, Copyable, Movable):`.
  - A generic function takes `[F: Trait]`.
- Math functions need imports, for example `from std.math import log2, sqrt`. Use the `std.` prefix for stdlib imports.
- `printf` and `cout`: keep a `print(...)` only if the interface or behavior clearly needs the output. Otherwise omit it. If you keep one, use `print(x)`.
- Use `def`, not `fn`. Declare locals with `var`. Do not use C++ `++`; write `+= 1`. Use `for _ in range(n)` for unused loop indices.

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

Trait example:
trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int:
        ...

@fieldwise_init
struct DoubleR(IntFn, Copyable, Movable):
    def call(self, x: Int) -> Int:
        return x * 2