# Port of ObjexxFCL tst/unit/string.functions.unit.cc.
# std::string and char const * arguments are both String; char is Int8; len/index are len_/index_.
from check import Checker
from objexx.string_functions import (
    is_blank, not_blank, has, hasi, has_prefix, has_prefixi, equali, lessthani, len_, len_trim,
    index_, indexi, scan, uppercase, strip, rstrip, pare, uppercased, ljustified, rjustified,
    trimmed, stripped, sized,
)


def ch(s: StringLiteral) -> Int8:
    return Int8(ord(s))


def main():
    var t = Checker()

    t.begin("StringFunctionsTest.Predicate")
    t.true(is_blank(String("")))
    t.true(is_blank(String(" ")))
    t.true(is_blank(String("  ")))
    t.false(is_blank(String("x")))
    t.true(not_blank(String("x")))
    t.true(has(String("cake"), String("ak")))
    t.true(has(String("cake"), "ak"))
    t.true(has(String("cake"), ch("a")))
    t.true(hasi(String("cake"), ch("a")))
    t.true(hasi(String("cake"), ch("K")))
    t.false(has(String("cake"), String("ax")))
    t.false(has(String("cake"), "ax"))
    t.false(has(String("cake"), ch("M")))
    t.false(hasi(String("cake"), ch("Z")))
    t.true(has_prefix(String("Cat and Dog"), String("Cat")))
    t.true(has_prefix(String("Cat and Dog"), "Cat"))
    t.false(has_prefix(String("Cat and Dog"), String("Bat")))
    t.false(has_prefix(String("Cat and Dog"), "Bat"))
    t.true(has_prefixi(String("Cat and Dog"), "CAT"))
    t.false(has_prefixi(String("Cat and Dog"), "BAT"))
    var s0 = String("Fish Tank")
    t.true(has_prefix(s0, "Fi"))
    t.true(has_prefixi(s0, "FIsh"))
    t.false(has_prefix(s0, "Fin"))
    t.false(has_prefixi(s0, "Fin"))

    t.begin("StringFunctionsTest.Comparison")
    t.true(equali(String("a"), "A"))
    t.false(equali(String("a"), "X"))
    t.true(lessthani(String("a"), "b"))
    t.true(lessthani("a", String("B")))
    t.true(lessthani(String("A"), "b"))
    var s = String("Fish")
    var u = String("FishY")
    t.eq(String("Fish"), s)
    t.true(equali(s, "fiSh"))
    t.false(equali(s, "fiShY"))
    t.false(equali(s, u))
    t.true(equali("fiSh", s))
    t.false(equali("fiShY", s))
    t.true(equali("FISH", "fiSh"))
    t.false(equali("FISH", "fiShY"))
    t.true(equali("FISH ", "fiSh "))
    t.false(equali("FISH", "fiSh "))
    t.false(equali("FISH ", "fiSh"))
    _ = uppercase(s)
    t.eq(String("FISH"), s)
    t.eq(String("FISH"), uppercased(s))
    t.true(lessthani(s, "fiShY"))
    t.false(lessthani(s, "fiSh"))
    t.true(lessthani(s, "GISH"))
    t.true(lessthani("aaa", "Z"))

    t.begin("StringFunctionsTest.Inspector")
    t.eq(UInt64(7), len_(String("Zip Cat")))
    t.eq(UInt64(4), len_(String("Zip ")))
    t.eq(UInt64(3), len_trim(String("Zip ")))
    t.eq(UInt64(1), index_(String("Cat in Hat"), "at"))
    t.eq(UInt64(8), index_(String("Cat in Hat"), "at", True))
    t.eq(UInt64(1), indexi(String("Cat in Hat"), "AT"))
    t.eq(UInt64(8), indexi(String("Cat in Hat"), "AT", True))
    t.eq(UInt64(1), scan(String("Cat in Hat"), "XaBt"))
    t.eq(UInt64(9), scan(String("Cat in Hat"), "XaBt", True))
    t.eq(UInt64(7), len_("Zip Cat"))
    t.eq(UInt64(4), len_("Zip "))
    t.eq(UInt64(3), len_trim("Zip "))
    t.eq(UInt64(1), index_("Cat in Hat", "at"))
    t.eq(UInt64(8), index_("Cat in Hat", "at", True))
    t.eq(UInt64(1), indexi("Cat in Hat", "AT"))
    t.eq(UInt64(8), indexi("Cat in Hat", "AT", True))
    t.eq(UInt64(1), scan("Cat in Hat", "XaBt"))
    t.eq(UInt64(9), scan("Cat in Hat", "XaBt", True))

    t.begin("StringFunctionsTest.Modifier")
    var m = String("Big Dog")
    _ = uppercase(m)
    t.eq(String("BIG DOG"), m)
    m = " Dog   "
    t.eq(String("Dog"), strip(m))
    m = " Dog   "
    t.eq(String(" Dog"), rstrip(m))
    m = "Doggy"
    t.eq(String("Dog"), pare(m, UInt64(3)))

    t.begin("StringFunctionsTest.Generator")
    t.eq(String("BIG DOG"), uppercased(String("Big Dog")))
    t.eq(String("Dog  "), ljustified(String("  Dog")))
    t.eq(String("  Dog"), rjustified(String("Dog  ")))
    t.eq(String("Dog"), trimmed(String("Dog  ")))
    t.eq(String("Dog"), stripped(String(" Dog   ")))
    t.eq(String("A lo"), sized(String("A long story"), UInt64(4)))

    t.begin("StringFunctionsTest.StripSpace")
    var f = String("  Fish ")
    t.eq(String("Fish"), stripped(f))
    _ = rstrip(f)
    t.eq(String("  Fish"), f)
    f = "  Cow  "
    _ = strip(f)
    t.eq(String("Cow"), f)

    t.begin("StringFunctionsTest.StripWhitespace")
    var w = String(" \x00\x00\t \t\x00\t Fish \t\x00 ")
    t.eq(UInt64(17), len_(w))
    t.eq(String("\x00\x00\t \t\x00\t Fish \t\x00"), stripped(w))

    t.begin("StringFunctionsTest.Pare")
    var p = String("Fish Tank")
    t.eq(String("Fish Tank"), pare(p, UInt64(12)))
    t.eq(String("Fish"), pare(p, UInt64(4)))

    t.finish("string")
