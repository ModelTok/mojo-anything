C++ to Mojo 1.2 translation reference

TASK FORMAT: Input gives a C++ unit, the Mojo interface to implement (signatures, sometimes with key lines such as `var lo = 0` as hints), and a C++ driver. Output only the Mojo code for the unit: the functions, structs and traits, matching the requested interface exactly (names, argument types, `raises`, return types). Do not port the driver or main. Port the unit's own printf/cout calls with `print(...)` when the unit itself prints (e.g. a function that prints each step). No markdown prose is needed.

CORE RULES
- A class or struct becomes `struct Name(Copyable, Movable):` with typed `var` fields. A constructor that only sets fields becomes `@fieldwise_init`; otherwise `def __init__(out self, ...)`.
- A `const` method takes `self`; a method that mutates takes `mut self`.
- `throw X("msg")` becomes `raise Error("msg")`, and the function is declared `raises`. A `catch` becomes `except:` inside a `try:`.
- Types: `int`, `long`, `size_t` -> `Int`; `double` -> `Float64`; `bool` -> `Bool`; `std::string` -> `String`. Compare chars as bytes, e.g. `s.as_bytes()[i] == 32`, or iterate `for b in s.as_bytes()`.
- `std::vector<T>` -> `List[T]` (`len(v)`, `v.append(x)`, `List[Int](length=n, fill=0)`). `std::map<K,V>` -> `Dict[K,V]` (`m.get(k, default)`). Return a local collection with `return m^`.
- A non-const reference parameter `T&` -> `mut v: T`; `const T&` -> a plain parameter.
- Integer division is `//`. `/` on Ints gives a float result, so use `//` for C++ int division.
- Operator overloads become dunders (`__add__`, `__eq__`). A template becomes a parameter list: `def f[T: Copyable & Movable](x: T)`.
- Use `def` for every function. Use `for i in range(n)` or `for _ in range(n)` for counted loops.
- Strings compare with `==`.

CALLABLES (std::function, lambdas, function objects)
- The requested interface defines a trait with a method, e.g. `trait IntFn(Copyable, Movable): def call(self, x: Int) -> Int: ...`. Implement it exactly as given.
- Implementing structs are written `struct DoubleR(IntFn, Copyable, Movable):` with the method body. If the struct has no fields, add `@fieldwise_init` above it so the driver's `DoubleR()` construction compiles. This fixed a "no matching function in initialization" build error.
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