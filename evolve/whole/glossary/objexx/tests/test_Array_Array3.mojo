# Port of ObjexxFCL tst/unit/Array.unit.cc and Array3.unit.cc.
# EXPECT_DEBUG_DEATH cases are not ported (bounds are debug_assert, off in the release build).
from check import Checker, il
from objexx.IndexRange import IndexRange
from objexx.Array1D import Array1D, Array1D_int
from objexx.Array2D import Array2D, Array2D_int, Array2D_bool
from objexx.Array3D import Array3D, Array3D_int
from objexx.Array3 import conformable, equal_dimensions
from objexx.Array_functions import allocated

comptime IR = IndexRange


def main():
    var t = Checker()

    t.begin("ArrayTest.DefaultConstruction")
    var A0 = Array2D_int()
    var B0 = Array2D_int()
    t.eq(UInt64(0), A0.size())
    _ = B0

    t.begin("ArrayTest.Construction2DIndexRangeInitializerList")
    var r = Array2D_int(IR(-1, 1), IR(-1, 1), il(1, 2, 3, 4, 5, 6, 7, 8, 9))
    t.eq(-1, r.l1())
    t.eq(1, r.u1())
    t.eq(-1, r.l2())
    t.eq(1, r.u2())
    var k = 1
    for i in range(-1, 2):
        for j in range(-1, 2):
            t.eq(Int32(k), r[i, j])
            k += 1
    var v = 0
    for e in r:
        v += 1
        t.eq(Int32(v), e)
    v = 10
    for ref e in r:
        v += 1
        e = Int32(v)
        t.eq(Int32(v), e)

    t.begin("ArrayTest.Swap3D")
    var A1 = Array3D_int(4, 4, 4, Int32(44))
    var tmp1 = Array3D_int(5, 5, 5, Int32(55))  # Mojo cannot call a mutating method on a temporary
    _ = tmp1.swap(A1)
    t.eq(IR(1, 5), A1.I1())
    t.eq(IR(1, 5), A1.I2())
    t.eq(IR(1, 5), A1.I3())
    t.eq(UInt64(5), A1.size1())
    t.eq(UInt64(5), A1.size2())
    t.eq(UInt64(5), A1.size3())
    t.eq(UInt64(5 * 5 * 5), A1.size())
    for i in range(Int(A1.size())):
        t.eq(Int32(55), A1[linear=i])

    t.begin("ArrayTest.LogicalNegation")
    var F = Array2D_bool(2, 2, False)
    t.false(F[1, 1])
    t.false(F[1, 2])
    t.false(F[2, 1])
    t.false(F[2, 2])

    t.begin("ArrayTest.EmptyComparisonElemental")
    var a2 = Array1D_int(0)
    var b2 = Array1D_int(0)
    t.eq(UInt64(0), a2.size())
    t.eq(UInt64(0), b2.size())

    t.begin("ArrayTest.Unallocated")
    var a3 = Array1D_int()
    t.false(a3.allocated())
    t.false(allocated(a3))

    t.begin("Array3Test.ConstructDefault")
    var A = Array3D_int()
    t.eq(UInt64(0), A.size())
    t.eq(UInt64(0), A.size1())
    t.eq(UInt64(0), A.size2())
    t.eq(UInt64(0), A.size3())
    t.eq(1, A.l1())
    t.eq(1, A.l2())
    t.eq(1, A.l3())
    t.eq(0, A.u1())
    t.eq(0, A.u2())
    t.eq(0, A.u3())
    t.eq(IR(), A.I1())
    t.eq(IR(), A.I2())
    t.eq(IR(), A.I3())

    t.begin("Array3Test.ConstructCopy")
    var B = A.copy()
    t.eq(A.size(), B.size())
    t.eq(A.size1(), B.size1())
    t.eq(A.size2(), B.size2())
    t.eq(A.size3(), B.size3())
    t.eq(A.l1(), B.l1())
    t.eq(A.l2(), B.l2())
    t.eq(A.l3(), B.l3())
    t.eq(A.u1(), B.u1())
    t.eq(A.u2(), B.u2())
    t.eq(A.u3(), B.u3())
    t.eq(A.I1(), B.I1())
    t.eq(A.I2(), B.I2())
    t.eq(A.I3(), B.I3())
    t.true(conformable(A, B))
    t.true(equal_dimensions(A, B))

    t.begin("Array3Test.ConstructOtherData")
    var Ad = Array3D[Float64](2, 2, 2)
    for i1 in range(Ad.l1(), Ad.u1() + 1):
        for i2 in range(Ad.l2(), Ad.u2() + 1):
            for i3 in range(Ad.l3(), Ad.u3() + 1):
                Ad[i1, i2, i3] = Float64(i1 + i2 + i3)
    var Bi = Array3D_int(Ad)
    t.eq(Ad.I1(), Bi.I1())
    t.eq(Ad.I2(), Bi.I2())
    t.eq(Ad.I3(), Bi.I3())
    t.true(conformable(Ad, Bi))
    t.true(equal_dimensions(Ad, Bi))
    for i1 in range(Ad.l1(), Ad.u1() + 1):
        for i2 in range(Ad.l2(), Ad.u2() + 1):
            for i3 in range(Ad.l3(), Ad.u3() + 1):
                t.eq(Int32(Ad[i1, i2, i3]), Bi[i1, i2, i3])
                t.eq(Ad[i1, i2, i3], Float64(Bi[i1, i2, i3]))

    t.begin("Array3Test.ConstructIndexes")
    var A3 = Array3D_int(3, 3, 3)
    t.eq(UInt64(27), A3.size())
    t.eq(UInt64(3), A3.size1())
    t.eq(UInt64(3), A3.size2())
    t.eq(UInt64(3), A3.size3())
    t.eq(1, A3.l1())
    t.eq(1, A3.l2())
    t.eq(1, A3.l3())
    t.eq(3, A3.u1())
    t.eq(3, A3.u2())
    t.eq(3, A3.u3())
    t.eq(IR(1, 3), A3.I1())
    t.eq(IR(1, 3), A3.I2())
    t.eq(IR(1, 3), A3.I3())

    t.begin("Array3Test.RangeBasedFor")
    var A4 = Array3D_int(2, 2, 2, il(1, 2, 3, 4, 5, 6, 7, 8))
    var w = 0
    for e in A4:
        w += 1
        t.eq(Int32(w), e)

    t.begin("Array3Test.Subscript")
    var S = Array3D_int(2, 2, 2, il(111, 112, 121, 122, 211, 212, 221, 222))
    t.eq(UInt64(8), S.size())
    t.eq(Int32(111), S[linear=0])
    t.eq(Int32(112), S[linear=1])
    t.eq(Int32(121), S[linear=2])
    t.eq(Int32(122), S[linear=3])
    t.eq(Int32(211), S[linear=4])
    t.eq(Int32(212), S[linear=5])
    t.eq(Int32(221), S[linear=6])
    t.eq(Int32(222), S[linear=7])
    t.eq(Int32(111), S[1, 1, 1])
    t.eq(Int32(112), S[1, 1, 2])
    t.eq(Int32(121), S[1, 2, 1])
    t.eq(Int32(122), S[1, 2, 2])
    t.eq(Int32(211), S[2, 1, 1])
    t.eq(Int32(212), S[2, 1, 2])
    t.eq(Int32(221), S[2, 2, 1])
    t.eq(Int32(222), S[2, 2, 2])

    t.begin("Array3Test.Predicates")
    var P1 = Array3D_int()
    t.false(P1.active())
    t.false(P1.allocated())
    t.true(P1.empty())
    t.true(P1.size_bounded())
    t.true(P1.owner())
    t.false(P1.proxy())
    var P2 = Array3D_int(2, 3, 2)  # Uninitialized
    t.true(P2.active())
    t.true(P2.allocated())
    t.false(P2.empty())
    t.true(P2.owner())
    t.false(P2.proxy())
    var P3 = Array3D_int(2, 3, 2, Int32(31459))
    t.true(P3.active())
    t.true(P3.allocated())
    t.false(P3.empty())
    t.true(P3.owner())
    t.false(P3.proxy())
    var P4 = Array3D_int(2, 2, 2, il(111, 112, 121, 122, 211, 212, 221, 222))
    t.true(P4.active())
    t.true(P4.allocated())
    t.false(P4.empty())
    t.true(P4.owner())
    t.false(P4.proxy())

    t.finish("Array_Array3")
