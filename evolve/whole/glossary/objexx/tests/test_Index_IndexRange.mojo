# Port of ObjexxFCL tst/unit/IndexRange.unit.cc and Index.unit.cc
from check import Checker
from objexx.Index import Index, swap_ as swap_index
from objexx.IndexRange import IndexRange, swap_ as swap_ir
from objexx.Omit import Omit


def main():
    var t = Checker()

    t.begin("IndexRangeTest.ConstructionConstantRange")
    var r = IndexRange(-3, 3)
    t.eq(IndexRange(-3, 3), r)
    t.eq(-3, r.l())
    t.eq(3, r.u())
    t.eq(UInt64(7), r.size())

    t.begin("IndexRangeTest.ConstructionCopy")
    var r2 = IndexRange(-3, 3)
    var s2 = r2
    t.eq(r2, s2)

    t.begin("IndexRangeTest.Assignment")
    var r3 = IndexRange(-3, 3)
    var s3 = IndexRange()
    t.eq(IndexRange(), s3)
    s3 = r3
    t.eq(r3, s3)

    t.begin("IndexRangeTest.Lifetime")
    var rp = List[IndexRange]()
    rp.append(IndexRange(-3, 5))
    t.eq(IndexRange(-3, 5), rp[0])

    t.begin("IndexRangeTest.Swap")
    var l = -3
    var u = 9
    var r5 = IndexRange(2 * l, u)
    var s5 = IndexRange(l, u + 3)
    t.eq(-6, r5.l())
    t.eq(9, r5.u())
    t.eq(-3, s5.l())
    t.eq(12, s5.u())
    _ = r5.swap(s5)
    t.eq(-6, s5.l())
    t.eq(9, s5.u())
    t.eq(-3, r5.l())
    t.eq(12, r5.u())
    swap_ir(s5, r5)
    t.eq(-6, r5.l())
    t.eq(9, r5.u())
    t.eq(-3, s5.l())
    t.eq(12, s5.u())

    t.begin("IndexTest.ConstructionConstantRange")
    var i1 = Index(3)
    t.true(Index(3) == i1)
    t.true(Index(2) != i1)
    t.true(Index(Omit()) != i1)
    t.eq(3, i1.i())
    t.eq(3, Int(i1))  # Conversion operator
    t.true(i1 == 3)  # Conversion operator

    t.begin("IndexTest.ConstructionCopy")
    var i2 = Index(-3)
    var j2 = i2
    t.true(i2 == j2)

    t.begin("IndexTest.ConstructionOmit")
    var i3 = Index(Omit())
    t.true(Index(Omit()) == i3)
    t.false(i3.initialized())

    t.begin("IndexTest.Assignment")
    var i4 = Index(-3)
    var j4 = Index()
    t.false(j4.initialized())
    j4 = i4
    t.true(i4 == j4)

    t.begin("IndexTest.Swap")
    var i5 = Index(2 * l)
    var q5 = Index(l)
    t.eq(-6, i5.i())
    t.eq(-3, q5.i())
    i5.swap(q5)
    t.eq(-6, q5.i())
    t.eq(-3, i5.i())
    swap_index(q5, i5)
    t.eq(-6, i5.i())
    t.eq(-3, q5.i())

    t.finish("Index_IndexRange")
