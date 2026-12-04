"""page.py: build the C++ -> Mojo 1.2 cheat sheet from compiled snippets.

Every Mojo block on the page is cut from a file in snips/ (built and run) or stale/ (rejected
by the compiler); the generator refuses to write the page if a file's result is not the
expected one. Output shown under a block is the program's real stdout.
"""
import html
import os
import re
import sys
import textwrap

ROOT = os.path.expanduser("~/cheatsheet-check")
OUT = sys.argv[1]
DATE = "2026-12-01"

# ---------------------------------------------------------------------------- page data
# Row: (cpp, mojo_file, show_output, note). Section: (id, title, intro, rows, traps)

S = []

S.append(("types", "Types and literals", "Fixed-width scalars are `Scalar[DType]` aliases; `Int` is pointer-sized (64-bit).", [
(r"""int i = 1;
long long l = 2;
ptrdiff_t n = 3;
size_t u = 4;
unsigned char c = 65;
double d = 1.5;
float f = 1.5f;
bool b = true;""", "t_types", False, ""),
(r"""int h = 0xFF;
int m = 0b101;
double e = 1e-3;
float f = 1.1f;
int a = 'a';
std::string z(1, 'b');
const char *s = "text";""", "t_literals", True, ""),
(r"""int a = -7, b = 2;
a / b;              // -3
a % b;              // -1 (sign of a)""", "t_intdiv", True, "`/` truncates as in C++; `%` and `//` floor."),
(r"""(int)x; (int)-x;   // x = 3.7: 3 -3
(double)k / 2;
(int8_t)300;        // 44
0u - 1;             // 4294967295
uint8_t c = 255; ++c;  // 0""", "t_cast", True, ""),
(r"""int y = INT_MAX;
y += 1;             // UB; wraps on x86
long long x = INT_MAX;
x += 1;""", "t_wrap", True, ""),
(r"""LLONG_MAX, LLONG_MIN
DBL_MAX
DBL_EPSILON
NAN, INFINITY
sizeof(double), sizeof(int)""", "t_limits", True, "`ulp(1.0)` equals `DBL_EPSILON`."),
], [
"`%` on a negative operand floors (`-7 % 2` is 1) while `/` truncates, so `(a / b) * b + a % b != a` for negatives. Write the remainder as `a - (a / b) * b`.",
"`Int` is 64-bit: arithmetic that relies on 32-bit `int` wrap-around must use `Int32`.",
"An untyped integer literal is `Int`; a float literal stays exact until it becomes `Float64` (see Floating point).",
]))

S.append(("vars", "Variables and constants", "", [
(r"""auto x = 3;
double y;
if (cond) y = 1.0;
else      y = 2.0;""", "v_var", False, ""),
(r"""constexpr int N = 3;
constexpr double G = 9.81;""", "v_comptime", False, ""),
(r"""double x = 1.0;
double &r = x;
r = 5.0;""", "v_ref", True, ""),
(r"""int counter = 0;            // global
void bump() { ++counter; }""", "v_state", False, "No mutable globals: carry state in a struct passed `mut`."),
(r"""std::swap(a, b);""", "v_swap", False, ""),
], [
"`x = 3` without `var` is an error: <q>implicit declaration of 'x' is not allowed</q>. `let` and `alias` are gone.",
"Module-level `var` is refused: <q>global variables are not supported</q>. Use `comptime` for constants.",
"Reading a `var` that may be unset is a compile error (<q>use of uninitialized value 'x'</q>), not undefined behaviour.",
]))

S.append(("funcs", "Functions and argument conventions", "Conventions: `imm` (default, read-only), `mut` (T&amp;), `var` (owned copy or moved-in value), `out` (constructs the result), `ref`, `deinit`.", [
(r"""double total(const std::vector<double> &v);
void scale(std::vector<double> &v, double k);
void consume(std::string s);
Pair make() { return Pair{1, 2}; }

scale(v, 3.0);
consume(std::move(s));
Pair p = make();""", "f_conv", True, ""),
(r"""double scale(double x, double k = 2.0);
double area(double r);
double area(double w, double h);
int total(std::initializer_list<int> xs);

scale(1.5); scale(1.5, 3.0);
area(2.0, 3.0); total({1, 2, 3});""", "f_basic", True, ""),
(r"""double check(double x) {
  if (x < 0) throw std::domain_error("negative");
  return x;
}
double caller() { return check(2.0); }""", "f_raises", False, ""),
(r"""template <class F> int apply(F f, int x) { return f(x); }
int k = 3;
auto times_k = [&](int x) { return x * k; };
apply(times_k, 5);""", "f_lambda", True, "1.2 warns that `k` is never used; it is captured. Spurious."),
(r"""int twice(int x) { return 2 * x; }
int apply(int (*f)(int), int x) { return f(x); }
apply(twice, 4);""", "f_fnptr", False, ""),
(r"""[[gnu::always_inline]] inline double sq(double x);
[[gnu::noinline]] double cube(double x);""", "f_inline", False, ""),
], [
"`read`, `inout`, `owned`, `borrowed` are refused (<q>'read' was removed; use 'imm'</q>; the others: <q>expected ')' in argument list</q>). `fn` too: <q>'fn' has been removed; use 'def' instead</q>.",
"A `def` does not raise unless it says `raises`; calling a raising function without it: <q>cannot call function that may raise in a context that cannot raise</q>.",
"A `mut` argument takes no `&amp;` at the call, so a call that mutates looks like one that does not: read the signature.",
"A runtime function-pointer type needs `thin`: `def(Int) -> Int` refuses a plain function.",
]))

S.append(("control", "Control flow", "", [
(r"""if (x > 10) ...
else if (x > 0) ...
else ...
int sign = x >= 0 ? 1 : -1;""", "c_if", False, ""),
(r"""bool ok = x > 0 && !(x == 3 || x == 4);
x & 4; x | 1; x ^ 1; x << 2; ~x;
5 & 4 == 4;     // 5 & (4 == 4) -> 1
0 < x < 10;     // (0 < x) < 10 -> true""", "c_logic", True, "x = 20."),
(r"""switch (code) {
case 1: ...; break;
case 2: case 3: ...; break;
default: ...;
}""", "c_switch", False, ""),
(r"""assert(n > 0 && "n must be positive");
if (n > 100) std::abort();""", "c_assert", False, ""),
(r"""assert(argc > 5);   // aborts unless NDEBUG""", "c_assert_off", True, ""),
], [
"Python precedence: comparisons bind looser than `&amp;`, `|`, `^`, so `5 &amp; 4 == 4` is `(5 &amp; 4) == 4`. Parenthesise every mixed expression.",
"`a < b < c` chains (`a < b and b < c`); in C++ it compares a `bool` with `c`.",
"`debug_assert` is compiled out of a default `mojo build`, as shown; a C++ `assert` is on unless `NDEBUG`.",
"No `switch`, fall-through or `goto`.",
]))

S.append(("loops", "Loops", "", [
(r"""for (int i = 0; i < 3; ++i)
for (int i = 10; i > 0; i -= 3)
for (int i = 2; i >= 0; --i)""", "l_range", True, ""),
(r"""int i = 0;
do { ++i; } while (i < 3);""", "l_while", True, ""),
(r"""int n = 3;
for (int i = 0; i < n; ++i) {
  n = 10;           // loop now runs to 10
}""", "l_once", True, ""),
(r"""for (auto &x : xs) x *= 2;
for (const auto &x : xs) std::cout << x;""", "l_ref", True, ""),
(r"""std::vector<H> xs;   // H holds a unique_ptr
for (auto &e : xs) *e.p += 10;""", "l_moveonly", True, ""),
], [
"The loop variable is read-only: `i += 2` inside `for` is <q>expression must be mutable for in-place operator destination</q>. A C++ loop that edits `i` becomes a `while`.",
"The variable is gone after the loop: <q>use of unknown declaration 'i'</q>. Keep a separate `var` when C++ reads it afterwards.",
"`range(n)` reads `n` once. There is no float `range`: use `while`.",
"`for e in xs` and `for ref e in xs` over move-only elements fail when instantiated: <q>List iteration requires the element to be `Copyable`</q>, and `mojo package` does not catch it. Loop by index.",
]))

S.append(("structs", "Structs, traits and lifecycle", "No classes, inheritance or virtual functions. A struct lists the traits it conforms to.", [
(r"""class Account {
  std::string owner; double balance;
public:
  Account(std::string o, double b = 0.0);
  double get() const { return balance; }
  void deposit(double x) { balance += x; }
  static std::string bank() { return "ACME"; }
};""", "s_struct", False, ""),
(r"""struct P { double x, y; };
P a{1.0, 2.0};
P b = a;
b.x = 5.0;""", "s_fieldwise", True, ""),
(r"""struct C {
  std::vector<int> xs{1, 2};
  C() = default;
  C(const C &o) : xs(o.xs) { puts("copy"); }
};
C b = a;""", "s_copy", True, ""),
(r"""struct R {
  std::string name;
  R(std::string n);
  R(R &&o);
  ~R();
};
{ R a("a"); R b = std::move(a); ... }
// ~R runs at the closing brace""", "s_life", True, "`deinit` printed before `end of scope`: destruction is after the last use."),
(r"""V2 operator+(V2, V2);
bool operator==(V2, V2);
std::ostream &operator<<(std::ostream &, V2);""", "s_ops", True, ""),
(r"""struct Grid {
  std::vector<double> v;
  double &operator[](int i) { return v[i]; }
};""", "s_getitem", True, ""),
(r"""struct Shape { virtual double area() const = 0; };
struct Sq : Shape { double s;
  double area() const override { return s * s; } };
template <class T> double total(const T &x)
{ return x.area(); }""", "s_trait", False, ""),
(r"""std::variant<int, std::string> v = 3;
if (std::holds_alternative<int>(v))
  std::get<int>(v);
v = std::string("x");""", "s_variant", True, "For a vector of base pointers, use a `Variant` of the concrete types."),
], [
"Values die after their last use, not at the closing brace. A scope guard (lock, timer, file) must be used at the point where C++ would destroy it.",
"`var b = a` copies only `ImplicitlyCopyable` types; for others: <q>cannot be implicitly copied ... you can copy it explicitly with '.copy()'</q>.",
"No default member initialisers (`var x: Int = 0` is <q>unknown tokens at the end of a declaration</q>): set every field in `__init__`.",
"`__del__` is deprecated (use `__deinit__`); a move constructor must be `__init__(out self, *, deinit move: Self)`. Any other name only gets a warning and is not used for moves. `@value` is removed: use `@fieldwise_init`.",
]))

S.append(("memory", "Memory and pointers", "", [
(r"""auto u = std::make_unique<Node>(1);
u->v = 2;
std::unique_ptr<Node> maybe = nullptr;
maybe = std::make_unique<Node>(3);""", "m_owned", True, ""),
(r"""auto s1 = std::make_shared<Node>(5);
auto s2 = s1;
s2->v = 6;
s1.use_count();     // 2""", "m_arc", True, "Count is 1: `s2` was destroyed after its last use."),
(r"""double x = 1.0;
double *p = &x;
*p = 3.0;""", "m_pointer", True, ""),
(r"""struct Node { double v; Node *next = nullptr; };
a.next = &b;
if (a.next) a.next->v = 9.0;""", "m_untracked", True, "From EnergyPlus porting: a nullable non-owning `T*`."),
(r"""double *p = new double[4];
for (int i = 0; i < 4; ++i) p[i] = i;
delete[] p;""", "m_alloc", True, ""),
(r"""auto addr = reinterpret_cast<intptr_t>(&x);
auto *p = reinterpret_cast<double *>(addr);""", "m_addr", True, ""),
], [
"`UnsafePointer` is deprecated in 1.2 (<q>use 'Pointer' instead</q>); positional `p[i]` is deprecated (<q>use `unsafe_offset=` instead</q>); `UnsafePointer[T].alloc(n)` is gone.",
"`alloc` returns an `Allocation` that must be consumed: a missing `dealloc` is a compile error (<q>'a' abandoned without being explicitly destroyed</q>).",
"A `Pointer` has no null value or default constructor: use `Optional[Pointer[...]]`.",
"`MutUntrackedOrigin` turns off lifetime checking: the pointee's lifetime is yours, as in C++.",
]))

S.append(("containers", "Containers and strings", "", [
(r"""std::vector<double> v(3, 0.0);
std::vector<double> w; w.reserve(10);
v.push_back(4.0);
v.back(); v.size(); w.size();
v.resize(6, 1.0);
v.insert(v.begin(), 9.0);
v.erase(v.begin()); v.pop_back();
std::find(v.begin(), v.end(), 4.0) != v.end();
v.clear();""", "k_vector", True, ""),
(r"""std::vector<int> v{1, 2};
auto w = v;
w.push_back(3);
auto m = std::move(w);""", "k_copy", True, ""),
(r"""std::vector<std::vector<double>>
  g(n, std::vector<double>(m, 0.0));
g[1][2] = 5.0;""", "k_2d", False, ""),
(r"""std::array<double, 3> a{};
a[1] = 2.0;""", "k_array", True, "`InlineArray` is gone in 1.2: `Array` from `std.collections`."),
(r"""std::map<std::string, int> m;
m["pear"] = 1; m["apple"] = 2;
for (auto &[k, v] : m) ...   // apple, pear
m.count("fig");
auto it = m.find("fig");
m.erase("pear");""", "k_dict", True, ""),
(r"""m["fig"];    // inserts 0, returns it""", "k_dict_miss", True, ""),
(r"""std::set<int> s;
s.insert(3); s.insert(3);
s.size(); s.count(3);""", "k_set", True, ""),
(r"""std::optional<int> find(const std::vector<int> &xs, int v);
if (o) *o;
find(xs, 9).value_or(-1);""", "k_optional", True, ""),
(r"""std::pair<int, double> pair() { return {1, 2.5}; }
std::get<0>(t); t.second;
auto [a, b] = pair();""", "k_tuple", True, ""),
(r"""std::string s = "héllo";
s.size();           // 6 bytes
s.find("l"); s.find("z");   // npos
s.substr(0, 3);
std::stod("1.5"); std::stoi("12");
s + "!"; t += std::to_string(42);""", "k_string", True, ""),
(r"""std::string s = "AZ";
(unsigned char)s[0]; s.size(); std::string(1, s[1]);""", "k_bytes", True, ""),
(r"""for (auto &c : s) c = std::toupper(c);
// "STRAßE é": bytes >= 0x80 unchanged""", "k_upper", True, ""),
(r"""std::to_string(0.1);   // "0.100000"
std::to_string(100.0); // "100.000000" """, "k_tostring", True, ""),
], [
"No negative indexing: `v[-1]` fails at compile time (<q>negative indexing is not supported, use e.g. `x[len(x) - 1]`</q>).",
"`var w = v` on a `List` is refused; write `.copy()` (C++ copy) or `^` (C++ move).",
"`d[k]` raises on a missing key instead of inserting; `Dict` iterates in insertion order, `std::map` in key order: sort the keys when the output order matters.",
"`len(s)` and `s[i]` on a `String` are refused: use `s.byte_length()`, `s[byte=i]`, `s.as_bytes()`. `find` returns -1.",
"`upper()` maps full Unicode (ß to SS, é to É) where `toupper` on bytes changes ASCII only; Mojo's case tables also differ from the JDK's on 90 code points.",
]))

S.append(("maths", "Maths and libm", "In 1.2 every standard module is under `std.`: `from std.math import ...`, not `from math import ...`.", [
(r"""#include <cmath>
std::sqrt(x); std::floor(-2.7); std::ceil(-2.7);
std::trunc(-2.7); std::atan2(1.0, 1.0) * 4 == M_PI;
std::abs(-3); std::fabs(-2.5);
std::isnan(std::log(-1.0));""", "math_imports", True, ""),
(r"""std::round(2.5);    // 3
std::round(-0.5);   // -1""", "math_round", True, "`round` rounds ties to even."),
(r"""std::fmod(-7.5, 2.0);   // -1.5""", "math_fmod", True, "Float `%` floors, like Python."),
(r"""std::pow(x, 0.5);   // x = 2: 1.4142135623730951""", "math_pow", True, "`x ** 0.5` is wrong in the 13th digit here."),
(r"""// q = NaN
std::min(1.0, q);   // 1.0  (q < 1.0 is false)
std::min(q, 1.0);   // NaN  (1.0 < q is false)""", "math_minmax", True, "Builtin `min`/`max` drop a NaN on either side."),
(r"""std::exp(x);   // glibc, as g++ links it""", "math_libm", True, "Counts of x where `std.math` and glibc differ, of 100,000 points."),
(r"""std::cbrt(x);   // x = 27
std::exp(1.0);""", "math_ffi", False, "glibc's `cbrt(27)` is 3.0000000000000004 from C too (checked with gcc 13.3, glibc 2.39)."),
], [
"Without `std.`: <q>unable to locate module 'math'</q>. There is no `sign` (<q>package 'math' does not contain 'sign'</q>).",
"`std.math` is not glibc: `exp` differed from glibc on 99,586 of 100,000 points, `log` on 3,639, `tan` on 5,397 (`sin`, `cos`, `sqrt`: 0). For bit-exact ports call libm with `external_call`.",
"Write C++ `min`/`max` as conditional expressions in C++ operand order. `std::min(a, b)` is `b if b < a else a`; ObjexxFCL `min` is `a if a < b else b`.",
]))

S.append(("fp", "Floating-point exactness", "Bit-exact ports fail on these first. The compiler gives no warning for any of them.", [
(r"""0.1 + 0.2;   // 0.30000000000000004""", "fp_literal", True, "Literals fold exactly; `Float64(...)` rounds each one first."),
(r"""a * b + c;   // a = 0.1, b = 10, c = -1
// g++ -O1 x86-64: 0""", "fp_contract", True, "Default `mojo build`: fused into an FMA."),
(r"""// g++ -ffp-contract=off: 0""", "fp_contract_off", True, "`mojo build --fp-mode contract=off`."),
(r"""float f = 1.1f; double d = 2.0;
f * d;          // f promoted to double
f * (float)d;""", "fp_mixed", True, ""),
(r"""(long long)x; (int)x;  // x = 1e300 at run time
// x86: LLONG_MIN, INT_MIN (UB)""", "fp_conv_run", True, ""),
(r"""(long long)1e300;  // constant""", "fp_conv_fold", True, "A folded conversion gives 0, not the run-time value."),
(r"""std::cout << 100.0 << ' ' << 1e16 << ' ' << 1e23;
// 100 1e+16 1e+23
std::cout << 1, std::cout << ", " << 2;""", "fp_print", True, ""),
(r"""double z = -0.0;
z; std::abs(z); z == 0.0;""", "fp_negzero", True, ""),
], [
"`mojo build` contracts `a * b + c` into fused multiply-adds by default; g++ 13 at `-O1` on x86-64 does not. Build ports with `--fp-mode contract=off` and record the C++ with the flags the real build uses (`-ffp-contract=off`).",
"Mixed `Float32`/`Float64` arithmetic is an error (<q>cannot be converted from 'Float64' to 'Float32'</q>): cast where C++ promotes.",
"`print` and `String(Float64)` give the shortest round-trip digits; `cout` gives 6 significant digits. Compare outputs as numbers. `String(Float64)` also hung on wasm32 and picked other digits than V8.",
"Out-of-range float to int: at run time `Int(x)` gives x86's `0x8000...` as C++ does, but a constant-folded conversion gave 0.",
]))

S.append(("errors", "Error handling", "", [
(r"""try { check(-1.0); }
catch (const std::exception &e) {
  std::cout << "caught " << e.what();
}
// cleanup: RAII or a scope guard""", "e_try", True, ""),
(r"""throw no_method(name);""", "e_raise_call", False, ""),
], [
"There is one `Error` type: no catch by exception type. Branch on the message, or return a `Variant`/`Optional`.",
"`raise f(...)` failed in mojo-anything's generated code (<q>aliasing values passed mutably to '__error__'</q>); the simple case here compiled, but binding first always works.",
"`o[]` on an `Optional` may raise, so it fails in a non-raising `def`: use `o.value()` after `if o:`.",
]))

S.append(("generics", "Generics, templates and comptime", "Compile-time parameters go in `[...]`, run-time arguments in `(...)`.", [
(r"""template <class T> T twice(T x) {
  if constexpr (std::is_floating_point_v<T>)
    return x * 2;
  else return x + x;
}""", "g_func", True, ""),
(r"""template <int N> struct Vec {
  std::vector<double> data = std::vector<double>(N);
  int size() const { return N; }
};""", "g_struct", False, ""),
(r"""template <class T> struct Box {
  std::vector<T> items;
  void push(T x) { items.push_back(std::move(x)); }
};""", "g_box", False, ""),
(r"""template <int N> int f() {
  static_assert(N > 0, "N must be positive");
  return N;
}""", "g_assert", False, ""),
(r"""using Real = double;
template <class T> bool is_double()
{ return std::is_same_v<T, double>; }""", "g_typeeq", False, ""),
(r"""constexpr int fact(int n) { ... }
constexpr int F5 = fact(5);""", "g_constexpr", False, ""),
], [
"Inside a struct, parameters are `Self.T`, `Self.N`.",
"A generic struct holding `List[T]` needs `T: Copyable &amp; Deinitable`; with `Copyable &amp; Movable` alone: <q>field 'items' has non-'Deinitable' type 'List[T]'</q>.",
"`constrained[...]()` is gone (<q>use of unknown declaration 'constrained'</q>): use `comptime assert`.",
]))

S.append(("ffi", "C interop", "`from std.ffi import external_call`: the symbol is resolved at link time against libc and libm.", [
(r"""extern "C" double cbrt(double);
cbrt(8.0);
strlen(s.c_str());""", "x_call", True, ""),
(r"""int e;
double m = frexp(8.0, &e);""", "x_ptrarg", True, ""),
(r"""extern "C" int add(int a, int b) { return a + b; }
// g++ -shared""", "x_export", False, "`mojo build --emit shared-lib`; `nm -D` lists `T add`."),
(r"""void *h = dlopen("libm.so.6", RTLD_NOW);
auto f = (double (*)(double))dlsym(h, "floor");
f(2.7);""", "x_dl", True, ""),
(r"""const char *home = std::getenv("HOME");""", "x_getenv", True, ""),
], [
"`external_call` checks nothing against a header: give exact C types (`Int32` for `int`, `Float64` for `double`, `Int`/`UInt` for 64-bit `long`).",
"`@export` without `abi(\"C\")` only warns (<q>@export requires an explicit 'abi()' effect</q>).",
"`as_c_string_slice()` and `.unsafe_ptr()` are deprecated: `as_c_string_span().ptr()`.",
"Plain `char` is unsigned on Linux arm, PowerPC, RISC-V and s390x: map it to `UInt8` there, `Int8` on x86.",
]))

S.append(("objexx", "ObjexxFCL / EnergyPlus", "From the EnergyPlus port's ObjexxFCL glossary (`evolve/whole/glossary/objexx`), built with `-I` on that folder.", [
(r"""Array1D_double a(3, 0.0);   // indices 1..3
a(1) = 2.5;
a[2] = 7.0;                 // linear, 0-based""", "o_array", True, ""),
(r"""min(1.0, q); min(q, 1.0); max(1.0, q);  // q = NaN
nint(2.5); nint(-2.5);""", "o_fmath", True, "Names that clash with Mojo built-ins take `_`: `min_`, `max_`, `abs_`."),
(r"""min(a, b);   // a < b ? a : b
max(a, b);   // a < b ? b : a""", "o_minmax", False, "Inline form, operands in the C++ order, so a NaN picks the same side."),
], [
"`a = b` on an ObjexxFCL array is `a.__assign__(b)`: Mojo's `=` rebinds.",
"Array element types need `ElementType` (`Copyable &amp; Defaultable &amp; Deinitable`).",
"Write float literals as `Float64(0.1)` so each one rounds as C++ rounds it.",
]))

GOTCHAS = [
"Build with the flags the port is checked with (`--Werror --fp-mode contract=off`). Under `--Werror`, the spurious <q>assignment ... was never used</q> warnings stop the build; three snippets here print one.",
"`Variant` breaks on 32-bit targets (riscv32, i686, x32): its tag is laid out past its size. Probe `List[Variant]` growth before trusting a new target.",
"Table-driven functions (case mapping, character classes) come from Mojo's own tables. Check them on every code point against the original, not only on recorded cases.",
"EmberJson joins escaped surrogate pairs with `|` instead of `+`, so code points on planes 2, 4 ... 16 read wrong. Send pairs as UTF-8.",
"A port follows the compiler its recording came from: undefined behaviour (signed overflow, out-of-range casts) can differ between gcc and clang.",
"A front door or test that writes beside a library a process may have loaded must write a new file and rename it into place.",
]

# Rejected or deprecated spellings: (file in stale/, shown line(s), what to write instead)
STALE = [
("a13_implicit", "x = 3", "`var x = 3` (1.0 sheet: <q>or `x = 3` on its first use</q>)"),
("a14_rawptr", "var p = UnsafePointer[Float64, MutAnyOrigin](unsafe_from_address=addr)", "`Pointer[Float64, MutAnyOrigin](unsafe_from_address=addr)` (1.0 sheet entry)"),
("b11_from_math", "from math import sqrt", "`from std.math import sqrt`"),
("b01_fn", "fn f() -> Int:", "`def f() -> Int:`"),
("b05_read", "def f(read x: Int) -> Int:", "`imm x: Int`, or nothing"),
("b02_owned", "def take(owned s: String):", "`var s: String`"),
("b03_inout", "def inc(inout x: Int):", "`mut x: Int`"),
("b06_let", "let x = 3", "`var x = 3`"),
("b07_alias", "alias N = 3", "`comptime N = 3`"),
("b08_value", "@value", "`@fieldwise_init` plus traits"),
("b09_inline_array", "var a = InlineArray[Float64, 3](fill=0.0)", "`Array[Float64, 3](fill=0.0)` from `std.collections`"),
("b10_constrained", "constrained[N > 0, \"N must be positive\"]()", "`comptime assert N > 0, \"...\"`"),
("b12_ptr_alloc", "var p = UnsafePointer[Float64].alloc(4)", "`alloc(Layout[Float64](count=4))` then `dealloc(a^)`"),
("b32_ptr_index", "p[0] = 1.0", "`p[unsafe_offset=0] = 1.0`"),
("b15_del", "def __del__(deinit self):", "`def __deinit__(deinit self):`"),
("b16_global", "var counter = 0", "a `comptime` constant or a state struct"),
("b13_len_string", "print(len(s))", "`s.byte_length()` or `len(s.codepoints())`"),
("b14_index_string", "print(s[1])", "`s[byte=1]` or `s[codepoint=1]`"),
("b17_neg_index", "print(xs[-1])", "`xs[len(xs) - 1]`"),
("b18_implicit_copy", "var b = a", "`a.copy()` or `a^`"),
("b30_optional_deref", "print(o[])", "`o.value()`"),
("b28_fnptr_nothin", "def apply(f: def(Int) -> Int, x: Int) -> Int:", "`def(Int) thin -> Int`"),
("a16_sign", "from std.math import sign", "`copysign`, or `1 if x >= 0 else -1`"),
("a17_Ref", "var r = Ref(x)", "`ref r = x`"),
("a18_is_alnum", "print(s.is_alpha_numeric())", "(not in 1.2; test bytes yourself)"),
("a20_pq", "from std.collections import PriorityQueue", "(not in 1.2)"),
]

# ---------------------------------------------------------------------------- helpers

def rc(d, n):
    return open(os.path.join(ROOT, d, n + ".rc")).read().strip()


def shown(d, n):
    src = open(os.path.join(ROOT, d, n + ".mojo"), encoding="utf-8").read().splitlines()
    regions, cur, on = [], [], False
    for line in src:
        if line.strip() == "# >":
            on, cur = True, []
            continue
        if line.strip() == "# <":
            on = False
            regions.append(textwrap.dedent("\n".join(cur)).strip("\n"))
            continue
        if on:
            cur.append(line)
    if not regions:
        regions = ["\n".join(src)]
    body = "\n\n".join(regions)
    # Prepend the file's imports whose names the shown code uses.
    imports = []
    for line in src:
        m = re.match(r"from (\S+) import (.*)", line)
        if m and line not in body:
            names = [x.strip().split(" as ")[-1] for x in m.group(2).split(",")]
            if any(re.search(r"\b" + re.escape(x) + r"\b", body) for x in names):
                imports.append(line)
    if imports:
        body = "\n".join(imports) + "\n" + body
    return body


def program_output(d, n):
    p = os.path.join(ROOT, d, n + ".out")
    return open(p, encoding="utf-8").read().rstrip("\n") if os.path.exists(p) else ""


def first_diag(d, n):
    lines = open(os.path.join(ROOT, d, n + ".clog"), encoding="utf-8").read().splitlines()
    for line in lines:
        m = re.search(r"constraint failed: (.*)", line)
        if m:
            return "error", m.group(1).strip()
    for kind in ("error", "warning"):
        for line in lines:
            m = re.search(r"\.mojo:\d+:\d+: (" + kind + r"): (.*)", line)
            if m:
                return m.group(1), m.group(2).strip()
    raise SystemExit(f"no diagnostic in {d}/{n}")


MOJO_KW = set("""def struct trait var ref mut out imm deinit raises raise try except finally if elif else for
while in return break continue pass and or not comptime from import as with True False None Self
capturing thin abi assert""".split())
CPP_KW = set("""int long double float bool char void auto const constexpr static struct class public private
return if else for while do switch case default break continue template typename using std
throw try catch true false nullptr new delete unsigned sizeof inline override virtual extern""".split())
TOK = re.compile(r'(?P<s>"(?:[^"\\]|\\.)*"|\'(?:[^\'\\]|\\.)*\')|(?P<w>[A-Za-z_][A-Za-z_0-9]*)|(?P<n>\b\d[\d.eExXa-fA-F_]*\b)|(?P<o>.)', re.S)


def highlight(code, lang):
    kw = MOJO_KW if lang == "mojo" else CPP_KW
    cm = "#" if lang == "mojo" else "//"
    res = []
    for line in code.split("\n"):
        # split off a comment that is not inside a string
        body, comment = line, ""
        i, inq = 0, None
        while i < len(line):
            c = line[i]
            if inq:
                if c == "\\":
                    i += 2
                    continue
                if c == inq:
                    inq = None
            elif c in "\"'":
                inq = c
            elif line.startswith(cm, i) and not (lang == "mojo" and False):
                body, comment = line[:i], line[i:]
                break
            i += 1
        out = []
        for m in TOK.finditer(body):
            t = m.group(0)
            e = html.escape(t)
            if m.group("s"):
                out.append(f'<span class="s">{e}</span>')
            elif m.group("w"):
                if t in kw:
                    out.append(f'<span class="k">{e}</span>')
                elif t[0].isupper() and lang == "mojo":
                    out.append(f'<span class="t">{e}</span>')
                else:
                    out.append(e)
            elif m.group("n"):
                out.append(f'<span class="n">{e}</span>')
            else:
                out.append(e)
        if comment:
            out.append(f'<span class="c">{html.escape(comment)}</span>')
        res.append("".join(out))
    return "\n".join(res)


def md(text):
    """Inline `code` and keep existing entities/tags (<q>)."""
    parts = re.split(r"(`[^`]+`)", text)
    out = []
    for p in parts:
        if p.startswith("`") and p.endswith("`"):
            out.append("<code>" + html.escape(p[1:-1], quote=False).replace("&amp;amp;", "&amp;") + "</code>")
        else:
            out.append(p)
    return "".join(out)

# ---------------------------------------------------------------------------- build

errors = []
compiled = []
results = []
body = []
toc = []
for sid, title, intro, rows, traps in S:
    toc.append(f'<a href="#{sid}">{html.escape(title)}</a>')
    body.append(f'<section id="{sid}"><h2>{html.escape(title)}</h2>')
    if intro:
        body.append(f'<p class="intro">{md(intro)}</p>')
    body.append('<div class="rows"><div class="hdr"><span>C++</span><span>Mojo 1.2</span></div>')
    for cpp, f, show_out, note in rows:
        r = rc("snips", f)
        expect_run = "-" if f == "x_export" else "0"
        if r != f"build=0 run={expect_run}":
            errors.append(f"{f}: {r}")
        compiled.append(f)
        out = program_output("snips", f)
        results.append(f"snips/{f}.mojo\t{r}\t{out!r}")
        mojo = shown("snips", f)
        cell = f'<pre class="code mojo">{highlight(mojo, "mojo")}</pre>'
        if show_out:
            if not out:
                errors.append(f"{f}: no output to show")
            cell += f'<div class="out"><span class="lbl">prints</span><pre>{html.escape(out)}</pre></div>'
        if note:
            cell += f'<p class="note">{md(note)}</p>'
        body.append(f'<div class="row"><pre class="code cpp">{highlight(cpp, "cpp")}</pre><div class="m">{cell}</div></div>')
    body.append("</div>")
    if traps:
        body.append('<aside class="traps"><h3>Traps</h3><ul>' + "".join(f"<li>{md(t)}</li>" for t in traps) + "</ul></aside>")
    body.append("</section>")

# stale table
toc.append('<a href="#stale">Rejected spellings</a>')
toc.append('<a href="#gotchas">Gotchas</a>')
st = ['<section id="stale" class="wide"><h2>Rejected or deprecated in 1.2</h2>',
      '<p class="intro">Each line was compiled in a minimal program with Mojo 1.2.0; the message is the compiler\'s. The first two are entries of the Mojo 1.0 cheat sheet.</p>',
      '<table><thead><tr><th>Written</th><th>Mojo 1.2 says</th><th>Write instead</th></tr></thead><tbody>']
for n, line, instead in STALE:
    r = rc("stale", n)
    kind, msg = first_diag("stale", n)
    if kind == "error" and not r.startswith("build=1"):
        errors.append(f"stale {n}: expected a failed build, got {r}")
    if kind == "warning" and not r.startswith("build=0"):
        errors.append(f"stale {n}: expected a build with a warning, got {r}")
    src = open(os.path.join(ROOT, "stale", n + ".mojo"), encoding="utf-8").read()
    if line not in src:
        errors.append(f"stale {n}: shown line not in file")
    compiled.append("stale/" + n)
    results.append(f"stale/{n}.mojo\t{r}\t{kind}: {msg}")
    if len(msg) > 170:
        msg = msg[:167].rstrip() + "..."
    badge = '<span class="badge err">error</span>' if kind == "error" else '<span class="badge warn">deprecated</span>'
    st.append(f'<tr><td><pre class="code mojo">{highlight(line, "mojo")}</pre></td><td>{badge} {html.escape(msg)}</td><td>{md(instead)}</td></tr>')
st.append("</tbody></table></section>")
body.extend(st)

body.append('<section id="gotchas" class="wide"><h2>Gotchas</h2><aside class="traps"><ul>' +
            "".join(f"<li>{md(g)}</li>" for g in GOTCHAS) + "</ul></aside>"
            '<p class="intro">Sources: the Mojo 1.0 cheat sheet in this folder, mojo-anything <code>docs/pitfalls.md</code>, '
            'and the EnergyPlus port\'s <code>evolve/whole/idioms.md</code> and ObjexxFCL glossary. Snippets and results: '
            '<code>~/cheatsheet-check/</code> in WSL.</p></section>')

if errors:
    print("REFUSING TO WRITE:\n" + "\n".join(errors))
    sys.exit(1)

n_ok = sum(1 for c in compiled if not c.startswith("stale/"))
n_bad = len(compiled) - n_ok
N = len(compiled)

CSS = r"""
:root{--bg:#fbfaf7;--fg:#1d1d1b;--muted:#5f5e59;--line:#dedbd2;--card:#ffffff;--code-bg:#f4f2ec;
--k:#8a3ffc;--s:#0f7b3f;--c:#7a7a72;--n:#b35900;--t:#0b63b5;--accent:#c2410c;--trap-bg:#fff5ec;--trap-line:#f0b37e;
--out-bg:#eef6f0;--out-line:#9fd1ae;--err:#b42318;--warn:#a15c00}
@media (prefers-color-scheme: dark){:root:not([data-theme="light"]){--bg:#141413;--fg:#ecebe6;--muted:#a3a29b;--line:#34332f;
--card:#1c1c1a;--code-bg:#232320;--k:#c4a5ff;--s:#7fd49b;--c:#8f8e86;--n:#f2a65a;--t:#7ab8f5;--accent:#f28c4b;
--trap-bg:#2a1f17;--trap-line:#8a4f24;--out-bg:#17261c;--out-line:#2f6b42;--err:#ff8a80;--warn:#f2b45a}}
:root[data-theme="dark"]{--bg:#141413;--fg:#ecebe6;--muted:#a3a29b;--line:#34332f;--card:#1c1c1a;--code-bg:#232320;
--k:#c4a5ff;--s:#7fd49b;--c:#8f8e86;--n:#f2a65a;--t:#7ab8f5;--accent:#f28c4b;--trap-bg:#2a1f17;--trap-line:#8a4f24;
--out-bg:#17261c;--out-line:#2f6b42;--err:#ff8a80;--warn:#f2b45a}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%}
body{margin:0;background:var(--bg);color:var(--fg);font:14px/1.45 system-ui,-apple-system,"Segoe UI",Roboto,Helvetica,Arial,sans-serif}
.wrap{max-width:1680px;margin:0 auto;padding:20px 16px 40px}
header h1{font-size:24px;margin:0 0 4px;letter-spacing:-.01em}
header p{margin:0 0 10px;color:var(--muted);max-width:90ch}
nav{display:flex;flex-wrap:wrap;gap:6px 14px;margin:8px 0 18px;font-size:13px}
nav a{color:var(--accent);text-decoration:none}
nav a:hover{text-decoration:underline}
main{columns:2 760px;column-gap:24px}
section{break-inside:avoid-column;background:var(--card);border:1px solid var(--line);border-radius:8px;padding:12px 12px 10px;margin:0 0 20px;display:inline-block;width:100%}
section.wide{column-span:all;display:block}
h2{font-size:16px;margin:0 0 6px;color:var(--accent)}
h3{font-size:12px;margin:0 0 4px;text-transform:uppercase;letter-spacing:.06em;color:var(--accent)}
.intro{margin:0 0 8px;color:var(--muted);font-size:13px}
.rows .hdr{display:grid;grid-template-columns:1fr 1fr;gap:8px;font-size:11px;text-transform:uppercase;letter-spacing:.08em;color:var(--muted);padding:0 2px 4px}
.row{display:grid;grid-template-columns:1fr 1fr;gap:8px;padding:6px 0;border-top:1px solid var(--line);break-inside:avoid}
.row>*{min-width:0}
pre{margin:0}
.code{background:var(--code-bg);border-radius:5px;padding:6px 8px;font:12px/1.4 ui-monospace,"Cascadia Code","SF Mono",Menlo,Consolas,"Liberation Mono",monospace;overflow-x:auto;white-space:pre}
.k{color:var(--k)}.s{color:var(--s)}.c{color:var(--c);font-style:italic}.n{color:var(--n)}.t{color:var(--t)}
.out{display:flex;gap:6px;align-items:flex-start;margin-top:4px;background:var(--out-bg);border-left:3px solid var(--out-line);border-radius:3px;padding:3px 6px}
.out pre{font:11.5px/1.35 ui-monospace,"Cascadia Code","SF Mono",Menlo,Consolas,monospace;white-space:pre-wrap;word-break:break-word}
.lbl{font-size:10px;text-transform:uppercase;letter-spacing:.06em;color:var(--muted);padding-top:1px;flex:none}
.note{margin:4px 0 0;font-size:12px;color:var(--muted)}
code{font:12px ui-monospace,"Cascadia Code","SF Mono",Menlo,Consolas,monospace;background:var(--code-bg);padding:0 3px;border-radius:3px}
q{quotes:"\201C" "\201D";font-family:ui-monospace,"Cascadia Code","SF Mono",Menlo,Consolas,monospace;font-size:11.5px}
.traps{background:var(--trap-bg);border-left:3px solid var(--trap-line);border-radius:4px;padding:8px 10px 6px;margin-top:8px}
.traps ul{margin:0;padding-left:18px}
.traps li{margin:0 0 4px;font-size:13px}
table{width:100%;border-collapse:collapse;font-size:13px;table-layout:fixed}
td{overflow-wrap:anywhere}
th{text-align:left;font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--muted);padding:4px 6px;border-bottom:1px solid var(--line)}
td{vertical-align:top;padding:5px 6px;border-bottom:1px solid var(--line)}
td:first-child{width:34%}
td .code{padding:3px 6px}
.badge{font-size:10px;text-transform:uppercase;letter-spacing:.05em;padding:1px 5px;border-radius:3px;border:1px solid currentColor}
.badge.err{color:var(--err)}.badge.warn{color:var(--warn)}
footer{margin-top:10px;color:var(--muted);font-size:12px;border-top:1px solid var(--line);padding-top:10px}
@media (max-width:700px){
 .row,.rows .hdr{grid-template-columns:1fr}
 .rows .hdr span:last-child{display:none}
 .row .cpp{opacity:.95}
 .row .cpp::before{content:"C++";display:block;font:10px system-ui,sans-serif;text-transform:uppercase;letter-spacing:.08em;color:var(--muted);margin-bottom:2px}
 .row .m .code::before{content:"Mojo 1.2";display:block;font:10px system-ui,sans-serif;text-transform:uppercase;letter-spacing:.08em;color:var(--muted);margin-bottom:2px}
 table,thead,tbody,tr,td{display:block;width:100%}
 thead{display:none}
 td:first-child{width:100%}
 tr{border-bottom:1px solid var(--line);padding:4px 0}
 td{border:0;padding:3px 0}
}
@media print{
 :root,:root[data-theme="dark"]{--bg:#fff;--fg:#000;--muted:#444;--line:#ccc;--card:#fff;--code-bg:#f3f3f3;--k:#5b21b6;--s:#166534;
  --c:#555;--n:#9a3412;--t:#1e40af;--accent:#9a3412;--trap-bg:#fff7ef;--trap-line:#e0a060;--out-bg:#f0f7f2;--out-line:#8cc09c;--err:#b42318;--warn:#8a4b00}
 @page{size:A4 landscape;margin:9mm}
 body{font-size:9pt;background:#fff}
 .wrap{max-width:none;padding:0}
 nav{display:none}
 main{columns:2;column-gap:6mm}
 section{border-color:#bbb;padding:6px;margin-bottom:8px}
 .code{font-size:7.6pt;white-space:pre-wrap;word-break:break-word;overflow:visible}
 .out pre,code,q{font-size:7.4pt}
 .traps li,.note,.intro,table{font-size:8pt}
 .row,tr,.traps li{break-inside:avoid}
}
"""

page = f"""<!doctype html>
<html lang="en-GB">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>C++ to Mojo 1.2</title>
<meta name="description" content="Side-by-side C++ to Mojo 1.2.0 cheat sheet; every Mojo snippet compiled with Mojo 1.2.0.">
<style>{CSS}</style>
</head>
<body>
<div class="wrap">
<header>
<h1>C++ &rarr; Mojo 1.2 cheat sheet</h1>
<p>For porting C++ to Mojo 1.2.0, where the result must match the C++ bit for bit. Left: C++. Right: the Mojo 1.2 form, cut from a program that was built with <code>mojo build</code> and run. A <em>prints</em> box shows that program's real output. Traps are places where Mojo compiles but behaves differently from C++, or rejects C++ habits.</p>
<nav>{"".join(toc)}</nav>
</header>
<main>
{"".join(body)}
</main>
<footer>Verified with Mojo 1.2.0 (2016d0cd) on {DATE}, {N} snippets compiled ({n_ok} built and run as shown, {n_bad} rejected or deprecated as shown). Host: x86-64 Linux (WSL Ubuntu 24.04), glibc 2.39.</footer>
</div>
</body>
</html>
"""
open(OUT, "w", encoding="utf-8").write(page)
open(os.path.join(ROOT, "results.txt"), "w", encoding="utf-8").write("\n".join(results) + "\n")
print(f"wrote {OUT}: {N} snippets ({n_ok} ok, {n_bad} rejected)")
