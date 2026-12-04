C++ to Mojo 1.2 translation reference

Task: you get a C++ unit plus the "Mojo interface asked for" (signatures, struct headers, fields). Output only the Mojo code (no printing/main), matching the requested names, signatures, and field names exactly. Follow the interface over any habits below.

Rules:
- A class or struct becomes `struct Name(Copyable, Movable):` with typed `var` fields. If the constructor only assigns fields in order, use `@fieldwise_init`. Otherwise write `def __init__(out self, ...)`.
- If the C++ has several constructors (e.g. default and value), write each as its own `def __init__(out self, ...)` overload, and ALSO make sure every constructor form the driver may call exists. A build failure "no matching function in initialization" means a needed constructor is missing or has the wrong signature or argument names. Add all constructors the C++ has, and consider a plain all-fields constructor too. For a struct with no C++ constructor, use `@fieldwise_init`.
- Generic structs with `[dt: DType]` use `Scalar[Self.dt]` for values. Create values with `Scalar[Self.dt](0)`. Do not mix `@fieldwise_init` with explicit `__init__` of the same signature.
- A `const` method takes `self`. A method that changes fields takes `mut self`.
- `throw X("msg")` becomes `raise Error("msg")`, and the function is marked `raises`. A `catch` becomes `try:` / `except:`.
- Types: `int`, `long`, `size_t` -> `Int`; `double` -> `Float64`; `bool` -> `Bool`; `std::string` -> `String`. A `char` comparison compares bytes (`for b in s.as_bytes():` with `b == 32`, or `s.as_bytes()[i]`).
- `std::vector<T>` -> `List[T]` (`len(v)`, `v.append(x)`, `List[Int](length=n, fill=0)`). `std::map<K,V>` -> `Dict[K,V]` (`m.get(k, default)`, `m[k] = v`).
- A non-const reference parameter `T&` becomes `mut v: T`. `const T&` becomes a plain parameter.
- Return local collections with `return m^`.
- Operator overloads become dunders (`__add__`, `__eq__`). A template becomes a parameter list (`def f[T: Copyable & Movable](x: T)`).
- Mutual recursion works in Mojo without forward declarations; just define the functions.
- Use `def`, `var`, and `range(a, b)` loops. Ports of `for(i=2;i<=n;i++)` use `range(2, n + 1)`.
- Port functions only, not printf/cout output.

Example:
@fieldwise_init
struct Account(Copyable, Movable):
    var owner: String
    var balance: Float64

    def withdraw(mut self, x: Float64) raises -> Float64:
        if x > self.balance:
            raise Error("insufficient")
        self.balance -= x
        return self.balance

def scale(mut v: List[Float64], k: Float64):
    for i in range(len(v)):
        v[i] *= k