C++ to Mojo 1.2:
- A class or struct becomes `struct Name(Copyable, Movable):` with typed `var` fields; a constructor that only sets fields becomes `@fieldwise_init`, otherwise `def __init__(out self, ...)`.
- A `const` method takes `self`; a method that changes fields takes `mut self`.
- `throw X("msg")` becomes `raise Error("msg")`, and the function says `raises`; a `catch` becomes `except:`.
- `int`, `long`, `size_t` become `Int`; `double` becomes `Float64`; `bool` becomes `Bool`; `std::string` becomes `String`; a `char` comparison compares bytes (`s.as_bytes()[i]`).
- `std::vector<T>` becomes `List[T]` (`len(v)`, `v.append(x)`, `List[Int](length=n, fill=0)`); `std::map<K, V>` becomes `Dict[K, V]` (`m.get(k, default)`).
- A non-const reference parameter `T&` becomes `mut v: T`; `const T&` becomes a plain parameter.
- Operator overloads become dunders (`operator+` is `__add__`, `operator==` is `__eq__`); a template becomes a parameter list (`def f[T: Copyable & Movable](x: T)`).
- `printf` and `std::cout` output in the original is the caller's business: port the functions, not the printing.

Example. C++:
struct Account {
    std::string owner; double balance;
    Account(std::string o, double b) : owner(o), balance(b) {}
    double withdraw(double x) { if (x > balance) throw std::runtime_error("insufficient"); balance -= x; return balance; }
};
int count_words(const std::string& s) {
    int n = 0; bool in = false;
    for (char c : s) { if (c == ' ') in = false; else if (!in) { in = true; n++; } }
    return n;
}
std::map<std::string, int> tally(const std::vector<std::string>& xs) {
    std::map<std::string, int> m; for (auto& x : xs) m[x]++; return m;
}
void scale(std::vector<double>& v, double k) { for (auto& x : v) x *= k; }

Mojo 1.2:
@fieldwise_init
struct Account(Copyable, Movable):
    var owner: String
    var balance: Float64

    def withdraw(mut self, x: Float64) raises -> Float64:
        if x > self.balance:
            raise Error("insufficient")
        self.balance -= x
        return self.balance


def count_words(s: String) -> Int:
    var n = 0
    var inside = False
    for b in s.as_bytes():
        if b == 32:
            inside = False
        elif not inside:
            inside = True
            n += 1
    return n


def tally(xs: List[String]) -> Dict[String, Int]:
    var m = Dict[String, Int]()
    for x in xs:
        m[x] = m.get(x, 0) + 1
    return m^


def scale(mut v: List[Float64], k: Float64):
    for i in range(len(v)):
        v[i] *= k
