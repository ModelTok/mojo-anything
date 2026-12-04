"""Anonymises one fill prompt: every EnergyPlus name becomes a short token, so the model reads the
logic and not the vocabulary, and prompts are shorter. The reply is mapped back before it is checked.

Renamed, with one token per entity on both the Mojo and the C++ side:
  T<n> types (struct/enum: Mojo `A__B__X`, C++ `A::B::X` or bare `X`)
  g<n> functions and methods (Mojo `A__B__f`, C++ `A::B::f` or bare `f`)
  f<n> fields, k<n> enum constants (Mojo may add a keyword `_`)
  a<n> parameters (Mojo `p_X`, C++ `X`), v<n> C++ locals
Kept: keywords, std / ObjexxFCL / libm API names, `state`/`self`, EnergyPlusData, string literals.
C++ comments are dropped (they would carry the names back in).
"""
import re

KEEP = set("""
alignas alignof and asm auto bool break case catch char char16_t char32_t class const constexpr const_cast
continue decltype default delete do double dynamic_cast else enum explicit export extern false float for
friend goto if inline int long mutable namespace new noexcept not nullptr operator or private protected
public register reinterpret_cast return short signed sizeof static static_assert static_cast struct switch
template this throw true try typedef typeid typename union unsigned using virtual void volatile while
std string string_view vector array map set unordered_map pair optional unique_ptr shared_ptr size_t
Real64 Real32 int64_t int32_t uint64_t min max abs pow exp log sqrt floor ceil sin cos tan fabs fmod round
nint mod sign isize size empty push_back emplace_back back front begin end resize reserve clear allocate
deallocate dimension redimension allocated l u l1 u1 l2 u2 sum maxval minval count first second find
insert erase at data length c_str substr npos to_string format value has_value reset get make_unique
state EnergyPlusData self Self def var ref mut out raises raise return if elif else for in while pass
True False None Int Int8 Int16 Int32 Int64 UInt8 UInt16 UInt32 UInt64 Float32 Float64 Bool String List
Dict Optional Array Pointer OwnedPointer ArcPointer MutUntrackedOrigin Error range len copy byte_length
as_bytes append Array1D Array2D Array3D IndexRange ObjexxFCL__Optional __assign__ linear unsafe_origin_cast
unsafe_mut_cast staticmethod comptime struct trait Copyable Defaultable Movable Equatable ImplicitlyCopyable
fieldwise_init abort print and or not is
""".split())
TOKEN = re.compile(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|//[^\n]*|/\*.*?\*/|\b[A-Za-z_]\w*\b', re.S)


class Anon:
    def __init__(self):
        self.fwd, self.back, self.n = {}, {}, {}

    def tok(self, kind, mojo, spellings):
        key = (kind, mojo)
        if key not in self.fwd:
            while True:  # skip numbers whose token is a real name in these texts (a local named v2)
                self.n[kind] = self.n.get(kind, 0) + 1
                t = f"{kind}{self.n[kind]}"
                if t not in self.used:
                    break
            self.fwd[key] = t
            self.back[t] = mojo
        t = self.fwd[key]
        for i, s in enumerate(spellings):
            if i == 0:
                if s not in self.alias or s in self.derived:  # an exact name beats another entity's short alias
                    self.alias[s] = t
                    self.derived.discard(s)
            elif s not in KEEP and s not in self.alias:
                self.alias[s] = t
                self.derived.add(s)
        return t

    def build(self, context, decl, cpp):
        self.alias, self.derived = {}, set()
        self.used = set(re.findall(r"\b\w+\b", context + decl + cpp))
        mojo_text = context + "\n" + decl
        for m in re.finditer(r"^\s*(?:@\w+\s*)?struct (\w+)", mojo_text, re.M):
            q = m.group(1)
            if q in KEEP:
                continue
            self.tok("T", q, [q, q.split("__")[-1], q.replace("__", "::")])
        for m in re.finditer(r"\bdef (\w+)", mojo_text):
            q = m.group(1)
            if q in KEEP or q.startswith("__") or q.startswith("libm_"):
                continue
            self.tok("g", q, [q, q.split("__")[-1].rstrip("_"), q.replace("__", "::")])
        for m in re.finditer(r"^\s+var (\w+):", mojo_text, re.M):
            q = m.group(1)
            if q not in KEEP:
                self.tok("f", q, [q, q.rstrip("_")])
        for m in re.finditer(r"^\s+comptime (\w+)", mojo_text, re.M):
            q = m.group(1)
            if q not in KEEP:
                self.tok("k", q, [q, q.rstrip("_")])
        for m in re.finditer(r"\b(p_\w+):", decl):
            self.tok("a", m.group(1), [m.group(1), m.group(1)[2:]])
        # C++ locals: names declared after a type in the function body
        body = cpp[cpp.find("{") + 1:] if "{" in cpp else cpp
        for m in re.finditer(r"(?:^|[;{(,]|\bfor\s*\()\s*(?:const\s+|static\s+|constexpr\s+)*[\w:<>]+\s*[&*]*\s+([A-Za-z_]\w*)\s*(?=[=;{(,)]|:(?!:))",
                             body, re.M):
            v = m.group(1)
            if v not in KEEP and v not in self.alias:
                self.tok("v", v, [v])
        for t in self.back:  # every token is new to the texts, or it would be mapped back wrongly
            assert t not in self.used, f"token {t} already in the text"

    def sub(self, text, cpp=False):
        def one(m):
            w = m.group(0)
            if w.startswith(("//", "/*")):
                return "" if cpp else w
            if w[0] in "\"'":
                return w
            return self.alias.get(w, w)
        if cpp:  # collapse qualified names first: EnergyPlus::A::B::x -> A__B__x
            text = re.sub(r"\b(?:EnergyPlus::)?((?:[A-Za-z_]\w*::)+[A-Za-z_]\w*)",
                          lambda m: m.group(1).replace("::", "__") if m.group(1).replace("::", "__") in self.alias else m.group(0), text)
        return TOKEN.sub(one, text)

    def restore(self, text):
        return TOKEN.sub(lambda m: m.group(0) if m.group(0)[0] in "\"'#" else self.back.get(m.group(0), m.group(0)), text)
