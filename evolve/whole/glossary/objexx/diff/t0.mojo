from objexx.IndexRange import IndexRange, swap_
from objexx.Index import Index
from objexx.Omit import Omit
from objexx.TypeTraits import TypeTraits, _cast


def main():
    var r = IndexRange(-3, 3)
    var s = IndexRange(5)
    swap_(r, s)
    print(r.l(), r.u(), r.size(), s.size(), IndexRange(Omit()).size(), r[2], r[linear=2])
    var lst: List[Int] = [2, 7]
    var t = IndexRange(lst)
    _ = t.grow(3)
    print(t.u(), t.isize(), Index(3) == 3, Index(Omit()) == Index())
    print(TypeTraits[Float64].width, TypeTraits[Int32].width, TypeTraits[Float64].precision)
    print(_cast[Int32, Float64](-2.7), _cast[Float64, Int](3), _cast[Int32, Float64](1e300), _cast[UInt8, Int](300))
    print(TypeTraits[Float64].debug_value(), TypeTraits[Int32].debug_value())
