"""Tests of the free gate steps: autofix.py's rules, fill.lint and fill.template. No API, no Mojo.
    python3 evolve/whole/test_gate.py
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import autofix, fill  # noqa: E402

fails = []


def eq(name, got, want):
    if got != want:
        fails.append(name)
        print(f"FAIL {name}\n  got  {got!r}\n  want {want!r}")


def fix(line, msg, cpp=""):
    return autofix.fix([line], [(1, 1, msg)], None, cpp)[0][0]


OWN = "value of type 'OwnedPointer[DataPlantData]' cannot be implicitly copied, it does not conform to 'ImplicitlyCopyable'"
REC = "value of type 'Rec' cannot be implicitly copied, it does not conform to 'ImplicitlyCopyable'"
eq("deref", fix("    if p_state.dataEnvrn.value().IsRain:", "'OwnedPointer[EnvironmentData]' value has no attribute 'IsRain'"),
   "    if p_state.dataEnvrn.value()[].IsRain:")
eq("alias of a state pointer is a ref", fix("    var d = p_state.dataPlnt.value()", OWN, "{ f(state.dataPlnt->a); }"),
   "    ref d = p_state.dataPlnt.value()")
eq("C++ reference is a ref", fix("    var r = p_state.dataX.value()[].recs[i]", REC, "{ auto &r = state.dataX->recs(i); r.a = 1; }"),
   "    ref r = p_state.dataX.value()[].recs[i]")
eq("C++ const reference is a ref", fix("    var r = p_state.dataX.value()[].recs[i]", REC, "{ Rec const &r(state.dataX->recs(i)); }"),
   "    ref r = p_state.dataX.value()[].recs[i]")
eq("C++ value is a copy", fix("    var r = p_state.dataX.value()[].recs[i]", REC, "{ Rec r = state.dataX->recs(i); r.a = 1; }"),
   "    var r = p_state.dataX.value()[].recs[i].copy()")
eq("C++ value held by a pointer is never copied", fix("    q = p_state.dataPlnt.value()", OWN, "{ q = state.dataPlnt; }"),
   "    q = p_state.dataPlnt.value()")
eq("assignment is a copy", fix("    p_state.a[].Value = p_v", REC, "{ a.Value = v; }"), "    p_state.a[].Value = p_v.copy()")
eq("a call is not copied", fix("    Store(p_state, p_v)", REC, "{ Store(state, v); }"), "    Store(p_state, p_v)")
eq("return is a copy", fix("    return neg", REC, "{ return neg; }"), "    return neg.copy()")
eq("optional present", fix("    if p_o is not None:", "'ObjexxFCL__Optional[Float64]' does not implement the '__isnot__' method"),
   "    if p_o.present():")
eq("pointer is-not-None is left alone", fix("    if p_state.d.value() is not None:", "'OwnedPointer[X]' does not implement the '__isnot__' method"),
   "    if p_state.d.value() is not None:")

eq("idiom for throw", [i[2:20] for i in fill.picked_idioms("{ throw x(); }") if "Raise" in i], ["Raise a value retu"])
eq("no idiom for a bare getter", fill.picked_idioms("{ return a; }"), [])
eq("every idiom can be picked", [i for i in fill.IDIOM_LIST if not any(i[2:].startswith(t) for t, _ in fill.IDIOM_WHEN)], [])
eq("every pattern has an idiom", [t for t, _ in fill.IDIOM_WHEN if not any(i[2:].startswith(t) for i in fill.IDIOM_LIST)], [])
for body in (["    pass"], ["    # no-op", "    pass", ""], ['    """doc"""', "    pass"], []):
    eq(f"pass is refused {body}", bool(fill.lint(body, "void f() { x = 1; }")), True)
eq("pass for empty C++", fill.lint(["    pass"], "void f(State &s) override\n{\n // nothing\n}"), None)
eq("pass for an unused-parameter cast", fill.lint(["    pass"], "void f(int a) { (void)a; }"), None)
eq("pass for = default", fill.lint(["    pass"], "X() = default;"), None)
eq("pass for a declaration-only C++", fill.lint(["    pass"], "void f();"), None)
eq("pass inside a branch is fine", fill.lint(["    if a:", "        pass", "    b()"], "void f() { if (a) {} b(); }"), None)
eq("real code is fine", fill.lint(["    x = 1"], "void f() { x = 1; }"), None)
eq("shifted index still refused", bool(fill.lint(["    a[i - 1] = 0"], "void f() { a(i) = 0; }")), True)

F = {"owner": "Ns__XData", "decl": "def clear_state(mut self) raises:"}
eq("template", fill.template(F, "void clear_state() override\n{\n  // c\n  new (this) XData();\n}"), ["    self = Ns__XData()"])
eq("template, other type", fill.template(F, "void clear_state() { new (this) YData(); }"), None)
eq("template, more statements", fill.template(F, "void clear_state() { new (this) XData(); n = 0; }"), None)
eq("template, arguments", fill.template(F, "void clear_state() { new (this) XData(3); }"), None)
eq("template, free function", fill.template({"owner": None, "decl": "def f()"}, "void f() { new (this) XData(); }"), None)
eq("template, self not mut", fill.template({"owner": "XData", "decl": "def clear_state(self) raises:"}, "void clear_state() { new (this) XData(); }"), None)
print("FAILED: " + ", ".join(fails) if fails else "all passed")
sys.exit(bool(fails))
