# Port of ObjexxFCL tst/unit/member.functions.unit.cc, random.unit.cc and time.unit.cc.
# &S::i is a compile-time getter (`def get_i(s: S) -> Int32`); { 1, 2, ... } of S is a List[S].
from check import Checker
from objexx.Array1D import Array1D, Array1D_int
from objexx.IndexRange import IndexRange
from objexx.Omit import Omit
from objexx.Optional import ObjexxFCL__Optional
from objexx.member_functions import sum, sum_sub, sum_product_sub, minval, maxval
from objexx.random import RANDOM_NUMBER, RANDOM_SEED
from objexx.time import date_and_time


@fieldwise_init
struct S(Copyable, Defaultable, Movable):
    var i: Int32

    def __init__(out self):
        self.i = 5


def get_i(s: S) -> Int32:
    return s.i


def s_list(*v: Int) -> List[S]:
    var r = List[S]()
    for x in v:
        r.append(S(Int32(x)))
    return r^


def i_list(*v: Int) -> List[Int32]:
    var r = List[Int32]()
    for x in v:
        r.append(Int32(x))
    return r^


def is_digit(b: UInt8) -> Bool:
    return b >= UInt8(ord("0")) and b <= UInt8(ord("9"))


def main():
    var t = Checker()

    t.begin("MemberFunctionsTest.SumContainer")
    var a1 = Array1D[S](IndexRange(5), S(2))
    t.eq(Int32(10), sum[get_i](a1))

    t.begin("MemberFunctionsTest.SumSub")
    var a2 = Array1D[S](s_list(1, 2, 3, 4, 5))
    var sub2 = Array1D[Int32](i_list(2, 3, 4))
    t.eq(Int32(9), sum_sub[get_i](a2, sub2))

    t.begin("MemberFunctionsTest.SumProductSub1Array")
    var a3 = Array1D[S](s_list(1, 2, 3, 4, 5))
    var sub3 = Array1D[Int32](i_list(2, 3, 4))
    t.eq(Int32(29), sum_product_sub[get_i, get_i](a3, sub3))

    t.begin("MemberFunctionsTest.SumProductSub2Array")
    var a4 = Array1D[Int32](i_list(1, 2, 1, 2, 1))
    var b4 = Array1D[S](s_list(1, 2, 3, 4, 5))
    var sub4 = Array1D[Int32](i_list(2, 3, 4))
    t.eq(Int32(15), sum_product_sub[get_i](a4, b4, sub4))

    t.begin("MemberFunctionsTest.MinvalContainer")
    var a5 = Array1D[S](s_list(3, 5, 3, 2, 6))
    t.eq(Int32(2), minval[get_i](a5))

    t.begin("MemberFunctionsTest.MaxvalContainer")
    var a6 = Array1D[S](s_list(3, 5, 3, 2, 6))
    t.eq(Int32(6), maxval[get_i](a6))

    t.begin("RandomTest.RandomNumber")
    var r: Float64 = -1.0
    RANDOM_NUMBER(r)
    t.true(0.0 <= r)
    t.true(r < 1.0)

    t.begin("RandomTest.RandomSeed")
    var size: Int32 = 0
    var put = Array1D[Int32](i_list(11, 22, 33))
    var get = Array1D[Int32](IndexRange(3))
    # Just run them
    RANDOM_SEED()
    RANDOM_SEED(size)
    RANDOM_SEED(Omit(), put)
    _ = put  # Mojo ends put at its last use, before the callee reads it through the Optional
    RANDOM_SEED(Omit(), Omit(), get)
    t.eq(Int32(2), size)  # seed_vals starts as { time, time }
    t.eq(Int32(11), get[1])  # get returns the seeds put above
    t.eq(Int32(33), get[3])

    t.begin("TimeTest.DateAndTime")
    var d = String()
    var tm = String()
    var z = String()
    var v = Array1D_int(IndexRange(8))
    date_and_time(d, tm, z, v)
    var db = d.as_bytes()
    t.eq(UInt64(8), UInt64(d.byte_length()))
    for i in range(8):
        t.true(is_digit(db[i]))
    var tb = tm.as_bytes()
    t.eq(UInt64(10), UInt64(tm.byte_length()))
    for i in range(6):
        t.true(is_digit(tb[i]))
    t.true(tb[6] == UInt8(ord(".")))
    for i in range(7, 10):
        t.true(is_digit(tb[i]))
    var zb = z.as_bytes()
    t.eq(UInt64(5), UInt64(z.byte_length()))
    t.true(zb[0] == UInt8(ord("+")) or zb[0] == UInt8(ord("-")))
    for i in range(1, 5):
        t.true(is_digit(zb[i]))
    t.true(Int32(2000) <= v[1])
    t.true(v[1] <= 9999)
    t.true(Int32(1) <= v[2])
    t.true(v[2] <= 12)
    t.true(Int32(1) <= v[3])
    t.true(v[3] <= 31)
    t.true(v[4] <= 840)  # +14 h offset is max
    t.true(Int32(0) <= v[5])
    t.true(v[5] <= 59)
    t.true(Int32(0) <= v[6])
    t.true(v[6] <= 59)
    t.true(Int32(0) <= v[7])
    t.true(v[7] <= 999)

    t.finish("member_random_time")
