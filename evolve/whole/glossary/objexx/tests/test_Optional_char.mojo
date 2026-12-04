# Port of ObjexxFCL tst/unit/Optional.unit.cc and char.functions.unit.cc.
# Optional_int_const is Optional_int (const dropped); `_` is Omit(); int( o ) and the implicit
# conversion are o(); C++ char literals are Int8(ord(...)).
from check import Checker
from objexx.Omit import Omit
from objexx.Optional import ObjexxFCL__Optional, Optional_int, Optional_int_const, Optional_string, Optional_string_const
from objexx.char_functions import equali, uppercase, to_lower, to_upper


def ch(s: StringLiteral) -> Int8:
    return Int8(ord(s))


def main():
    var t = Checker()

    t.begin("OptionalTest.ConstructionDefault")
    var o1 = Optional_int_const()
    t.true(Optional_int_const() == o1)
    t.true(Optional_int_const(Int32(2)) != o1)
    t.true(Optional_int_const(Omit()) == o1)
    t.false(o1.present())

    t.begin("OptionalTest.ConstructionOmit")
    var o2 = Optional_int_const(Omit())
    t.true(Optional_int_const() == o2)
    t.true(Optional_int_const(Int32(2)) != o2)
    t.true(Optional_int_const(Omit()) == o2)
    t.false(o2.present())

    t.begin("OptionalTest.ConstructionValue")
    var o3 = Optional_int_const(Int32(33))
    t.eq(Int32(33), o3())
    t.true(o3 == Int32(33))

    t.begin("OptionalTest.ConstructionExpression")
    var o4 = Optional_int_const(Int32(33 * 2))
    t.eq(Int32(66), o4())
    t.true(o4 == Int32(66))

    t.begin("OptionalTest.ConstructionCopy")
    var o5 = Optional_int(Int32(33))
    var c5 = o5.copy()
    t.eq(Int32(33), c5())
    t.true(c5 == Int32(33))

    t.begin("OptionalTest.ConstructionCopyConst")
    var o6 = Optional_int_const(Int32(33))
    var c6 = o6.copy()
    t.eq(Int32(33), c6())
    t.true(c6 == Int32(33))

    t.begin("OptionalTest.AssignmentValue")
    var i7: Int32 = -3
    var o7 = Optional_int(i7)
    o7.__assign__(Int32(42))
    t.true(o7 == Int32(42))
    t.eq(Int32(42), i7)

    t.begin("OptionalTest.AssignmentOmit")
    var i8: Int32 = -3
    var o8 = Optional_int(i8)
    o8.__assign__(Omit())
    t.true(Optional_int(Omit()) == o8)
    t.false(o8.present())
    t.true(o8 != Int32(-3))
    _ = i8

    t.begin("OptionalTest.StringFromLiteral")
    var o9 = Optional_string_const(String("A literal string"))
    t.true(o9 == String("A literal string"))
    t.eq(String("A literal string"), o9())
    t.true(o9.present())
    t.true(o9 != String("Some other string"))

    t.begin("OptionalTest.StringAssignment")
    var s10 = String("A literal string")
    var o10 = Optional_string(s10)
    t.true(o10 == String("A literal string"))
    t.eq(String("A literal string"), o10())
    t.true(o10.present())
    t.true(o10 != String("Some other string"))
    o10.__assign__(String("New string"))
    t.eq(String("New string"), o10())
    t.eq(String("New string"), s10)

    t.begin("OptionalTest.ConstReference")
    var i11: Int32 = 42
    ref j11 = i11
    var o11 = Optional_int_const(j11)
    t.eq(Int32(42), o11())
    _ = i11  # Mojo ends a variable at its last use: keep it alive while the Optional reads it
    i11 = 56
    t.eq(Int32(56), o11())
    _ = i11  # keeps the store above, seen only through o11

    t.begin("OptionalTest.ConstOptionalFromNonPresentNonConstOptional")
    var o12 = Optional_int()
    var c12 = o12.copy()
    t.false(c12.present())

    t.begin("OptionalTest.ConstOptionalFromConst")
    var i13: Int32 = 42
    var c13 = Optional_int_const(i13)
    t.eq(Int32(42), c13())
    _ = i13  # Mojo ends a variable at its last use: keep it alive while the Optional reads it
    i13 = 56
    t.eq(Int32(56), c13())
    t.false(c13.own())
    _ = i13

    t.begin("OptionalTest.ConstOptionalFromConstRef")
    var i14: Int32 = 42
    ref r14 = i14
    var c14 = Optional_int_const(r14)
    t.eq(Int32(42), c14())
    _ = i14  # Mojo ends a variable at its last use: keep it alive while the Optional reads it
    i14 = 56
    t.eq(Int32(56), c14())
    t.false(c14.own())
    _ = i14

    t.begin("OptionalTest.ConstOptionalFromNonConstOptional")
    var i15: Int32 = 42
    var o15 = Optional_int(i15)
    var c15 = o15.copy()
    t.eq(Int32(42), c15())
    _ = i15  # Mojo ends a variable at its last use: keep it alive while the Optional reads it
    i15 = 56
    t.eq(Int32(56), c15())
    t.false(c15.own())
    o15.__assign__(Int32(123))
    t.eq(Int32(123), c15())
    _ = i15

    t.begin("charFunctionsTest.Comparison")
    t.true(equali(ch("a"), ch("A")))
    t.false(equali(ch("a"), ch("X")))

    t.begin("charFunctionsTest.Modifier")
    var s = ch("f")
    t.eq(ch("f"), s)
    _ = uppercase(s)
    t.eq(ch("F"), s)
    t.true(equali(s, ch("F")))
    t.true(equali(s, ch("f")))
    t.eq(ch("F"), uppercase(s))

    t.begin("charFunctionsTest.Generator")
    var s2 = ch("F")
    t.eq(ch("f"), to_lower(s2))
    t.eq(ch("F"), to_upper(s2))

    t.finish("Optional_char")
