# Array.functions: Array Functions (ObjexxFCL/Array.functions.hh)
#
# A template over the abstract base Array< T > becomes one overload per concrete array
# (Array1D, Array2D, Array3D); Array1< T > parameters are Array1D. all, any and abs collide
# with Mojo built-ins: all_, any_, abs_. Numeric templates take Scalar[dt] elements.

from std.math import abs as _std_abs
from .Array import ObjexxFCL__Array
from .Array1D import Array1D
from .Array2D import Array2D
from .Array3D import Array3D
from .Fmath import sign as _sign
from .TypeTraits import ElementType, _cast


# allocation /////

def allocated[A: ObjexxFCL__Array](a: A) -> Bool:
    return a.allocated()


# all /////

def all_(a: Array1D[Bool]) -> Bool:
    debug_assert(a.size_bounded())
    if a.empty():
        return True
    for i in range(a.isize()):
        if not a[linear=i]:
            return False
    return True


def all_(a: Array2D[Bool]) -> Bool:
    debug_assert(a.size_bounded())
    if a.empty():
        return True
    for i in range(a.isize()):
        if not a[linear=i]:
            return False
    return True


def all_(a: Array3D[Bool]) -> Bool:
    debug_assert(a.size_bounded())
    if a.empty():
        return True
    for i in range(a.isize()):
        if not a[linear=i]:
            return False
    return True


# any /////

def any_(a: Array1D[Bool]) -> Bool:
    debug_assert(a.size_bounded())
    if a.empty():
        return False
    for i in range(a.isize()):
        if a[linear=i]:
            return True
    return False


def any_(a: Array2D[Bool]) -> Bool:
    debug_assert(a.size_bounded())
    if a.empty():
        return False
    for i in range(a.isize()):
        if a[linear=i]:
            return True
    return False


def any_(a: Array3D[Bool]) -> Bool:
    debug_assert(a.size_bounded())
    if a.empty():
        return False
    for i in range(a.isize()):
        if a[linear=i]:
            return True
    return False


# abs /////  (elements through std::abs: fabs for floats, so abs_( -0.0 ) element is +0.0)

def abs_[dt: DType](a: Array1D[Scalar[dt]]) -> Array1D[Scalar[dt]]:
    debug_assert(a.size_bounded())
    var r = a.copy()
    for i in range(a.isize()):
        r[linear=i] = _std_abs(r[linear=i])
    return r^


# sign /////

def sign[dx: DType, dt: DType](x: Scalar[dx], a: Array1D[Scalar[dt]]) -> Array1D[Scalar[dx]]:
    debug_assert(a.size_bounded())
    var r = Array1D[Scalar[dx]](a)
    for i in range(a.isize()):
        r[linear=i] = _sign(x, r[linear=i])
    return r^


# count /////

def count(a: Array1D[Bool]) -> UInt64:
    debug_assert(a.size_bounded())
    var c: UInt64 = 0
    for i in range(a.isize()):
        if a[linear=i]:
            c += 1
    return c


def count(a: Array2D[Bool]) -> UInt64:
    debug_assert(a.size_bounded())
    var c: UInt64 = 0
    for i in range(a.isize()):
        if a[linear=i]:
            c += 1
    return c


def count(a: Array3D[Bool]) -> UInt64:
    debug_assert(a.size_bounded())
    var c: UInt64 = 0
    for i in range(a.isize()):
        if a[linear=i]:
            c += 1
    return c


# lbound /////

def lbound[T: ElementType](a: Array3D[T], dim: Int) -> Int:
    if dim == 1:
        return a.l1()
    elif dim == 2:
        return a.l2()
    elif dim == 3:
        return a.l3()
    else:
        debug_assert(False)
        return 0


# ubound /////

def ubound[T: ElementType](a: Array3D[T], dim: Int) -> Int:
    if dim == 1:
        debug_assert(a.I1().bounded())
        return a.u1()
    elif dim == 2:
        return a.u2()
    elif dim == 3:
        return a.u3()
    else:
        debug_assert(False)
        return 0


# size /////

def size[A: ObjexxFCL__Array](a: A) -> UInt64:
    debug_assert(a.size_bounded())
    return a.size()


def isize[A: ObjexxFCL__Array](a: A) -> Int:
    return Int(size(a))


# pack /////

def pack[T: ElementType](a: Array1D[T], mask: Array1D[Bool]) -> Array1D[T]:
    debug_assert(a.size_bounded())
    debug_assert(a.conformable(mask))
    var n = 0
    for i in range(mask.isize()):
        if mask[linear=i]:
            n += 1
    var r = Array1D[T](n)
    var k = 0
    for i in range(mask.isize()):
        if mask[linear=i]:
            r[linear=k] = a[linear=i].copy()
            k += 1
    return r^


# sum /////

def sum[dt: DType](a: Array1D[Scalar[dt]]) -> Scalar[dt]:
    debug_assert(a.size_bounded())
    var r = Scalar[dt](0)
    for i in range(a.isize()):
        r += a[linear=i]
    return r


def sum[dt: DType](a: Array2D[Scalar[dt]]) -> Scalar[dt]:
    debug_assert(a.size_bounded())
    var r = Scalar[dt](0)
    for i in range(a.isize()):
        r += a[linear=i]
    return r


def sum[dt: DType](a: Array3D[Scalar[dt]]) -> Scalar[dt]:
    debug_assert(a.size_bounded())
    var r = Scalar[dt](0)
    for i in range(a.isize()):
        r += a[linear=i]
    return r


# maxval /////  (std::max( r, x ) is ( r < x ? x : r ))

def maxval[dt: DType](a: Array1D[Scalar[dt]]) -> Scalar[dt]:
    debug_assert(a.size_bounded())
    var r = Scalar[dt].MIN_FINITE if a.empty() else a[linear=0]
    for i in range(1, a.isize()):
        r = a[linear=i] if r < a[linear=i] else r
    return r


def maxval[dt: DType](a: Array2D[Scalar[dt]]) -> Scalar[dt]:
    debug_assert(a.size_bounded())
    var r = Scalar[dt].MIN_FINITE if a.empty() else a[linear=0]
    for i in range(1, a.isize()):
        r = a[linear=i] if r < a[linear=i] else r
    return r


def maxval[dt: DType](a: Array3D[Scalar[dt]]) -> Scalar[dt]:
    debug_assert(a.size_bounded())
    var r = Scalar[dt].MIN_FINITE if a.empty() else a[linear=0]
    for i in range(1, a.isize()):
        r = a[linear=i] if r < a[linear=i] else r
    return r
