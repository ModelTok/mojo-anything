# member.functions: Member Function Templates (ObjexxFCL/member.functions.hh)
#
# A pointer to data member ( Member C::* pmem, used as e.*pmem ) becomes a compile-time
# getter parameter `pmem: def(T) capturing[_] -> Scalar[dt]` returning that member, e.g.
#   def S_i(s: S) -> Int32: return s.i      sum[S_i](a)   for   sum( a, &S::i )
# The Container template is Array1D (and List for std::vector); SubArray is Array1D[Int32].
# Member is a Scalar[dt].

from .Array1D import Array1D
from .TypeTraits import ElementType


# Sum of All Members of a Container
def sum[T: ElementType, dt: DType, //, pmem: def(T) capturing[_] -> Scalar[dt]](c: Array1D[T]) -> Scalar[dt]:
    var s = Scalar[dt](0)
    for i in range(c.begin(), c.end()):
        s += pmem(c[linear=i])
    return s


def sum[T: ElementType, dt: DType, //, pmem: def(T) capturing[_] -> Scalar[dt]](c: List[T]) -> Scalar[dt]:
    var s = Scalar[dt](0)
    for i in range(len(c)):
        s += pmem(c[i])
    return s


# Sum of Members of an Array at Subscripts
def sum_sub[
    T: ElementType, dt: DType, //, pmem: def(T) capturing[_] -> Scalar[dt]
](a: Array1D[T], sub: Array1D[Int32]) -> Scalar[dt]:
    var s = Scalar[dt](0)
    for i in range(sub.l(), sub.u() + 1):
        s += pmem(a[Int(sub[i])])
    return s


# Sum of Product of Two Members of an Array at Subscripts
def sum_product_sub[
    T: ElementType,
    dt: DType,
    //,
    pmem1: def(T) capturing[_] -> Scalar[dt],
    pmem2: def(T) capturing[_] -> Scalar[dt],
](a: Array1D[T], sub: Array1D[Int32]) -> Scalar[dt]:
    var s = Scalar[dt](0)
    for i in range(sub.l(), sub.u() + 1):
        ref a_j = a[Int(sub[i])]
        s += pmem1(a_j) * pmem2(a_j)
    return s


# Sum of Product of Elements of an Array with Members of an Array at Subscripts
def sum_product_sub[
    T: ElementType, dt: DType, //, pmem: def(T) capturing[_] -> Scalar[dt]
](a: Array1D[Scalar[dt]], b: Array1D[T], sub: Array1D[Int32]) -> Scalar[dt]:
    var s = Scalar[dt](0)
    for i in range(sub.l(), sub.u() + 1):
        var j = Int(sub[i])
        s += a[j] * pmem(b[j])
    return s


# Sum of Product of Members of Elements of an Array with Members of an Array at Subscripts
def sum_product_sub[
    T1: ElementType,
    O: ElementType,
    T2: ElementType,
    dt: DType,
    //,
    pmemo: def(T1) capturing[_] -> O,
    pmem1: def(O) capturing[_] -> Scalar[dt],
    pmem2: def(T2) capturing[_] -> Scalar[dt],
](a: Array1D[T1], b: Array1D[T2], sub: Array1D[Int32]) -> Scalar[dt]:
    var s = Scalar[dt](0)
    for i in range(sub.l(), sub.u() + 1):
        var j = Int(sub[i])
        s += pmem1(pmemo(a[j])) * pmem2(b[j])
    return s


# Array of Array Members at Subscripts
def array_sub[
    T: ElementType, dt: DType, //, pmem: def(T) capturing[_] -> Scalar[dt]
](a: Array1D[T], sub: Array1D[Int32]) -> Array1D[Scalar[dt]]:
    var r = Array1D[Scalar[dt]](sub.isize())
    var k = 1
    for i in range(sub.l(), sub.u() + 1):
        r[k] = pmem(a[Int(sub[i])])
        k += 1
    return r^


# Minimum Value of All Members of a Container  (std::min( v, x ) is ( x < v ? x : v ))
def minval[T: ElementType, dt: DType, //, pmem: def(T) capturing[_] -> Scalar[dt]](c: Array1D[T]) -> Scalar[dt]:
    var v = Scalar[dt].MAX_FINITE if c.begin() == c.end() else pmem(c[linear=0])
    for i in range(c.begin(), c.end()):
        var x = pmem(c[linear=i])
        v = x if x < v else v
    return v


# Maximum Value of All Members of a Container  (std::max( v, x ) is ( v < x ? x : v ))
def maxval[T: ElementType, dt: DType, //, pmem: def(T) capturing[_] -> Scalar[dt]](c: Array1D[T]) -> Scalar[dt]:
    var v = Scalar[dt].MIN_FINITE if c.begin() == c.end() else pmem(c[linear=0])
    for i in range(c.begin(), c.end()):
        var x = pmem(c[linear=i])
        v = x if v < x else v
    return v
