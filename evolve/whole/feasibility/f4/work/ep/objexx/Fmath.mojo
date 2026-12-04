# Fmath: Fortran Intrinsic-Equivalent and General Math Functions (ObjexxFCL/Fmath.hh)
#
# Arithmetic templates take any Scalar[dt] (Float64, Float32, Int32, Int64, UInt64, ...).
# C++ int results are Int32 (integer widths kept). min, max and abs collide with Mojo
# built-ins: min_, max_, abs_.
#
# NaN behaviour is the C++ overload resolution's:
#  min( double, double ) is ObjexxFCL's ( a < b ? a : b ): min_( 1.0, nan ) is nan, min_( nan, 1.0 ) is 1.0
#  min( float, float ) is std::min ( b < a ? b : a ):       min_( 1.0f, nan ) is 1.0f, min_( nan, 1.0f ) is nan
#  max is ( a < b ? b : a ) for both.
# Variadic min/max reduce pairwise exactly as the C++ recursion does.

from std.ffi import external_call
from std.math import sqrt, ceil
from .TypeTraits import _cvtt32, _cvtt64

comptime SSize = Int64  # std::intmax_t


# min /////

# min( a, b ): ObjexxFCL's overloads (int, unsigned long, double) and std::min for the rest
def min_[dt: DType](a: Scalar[dt], b: Scalar[dt]) -> Scalar[dt]:
    comptime if dt == DType.float32 or dt == DType.float16 or dt == DType.bfloat16:
        return b if b < a else a  # std::min
    else:
        return a if a < b else b


# min( a, b, c )
def min_[dt: DType](a: Scalar[dt], b: Scalar[dt], c: Scalar[dt]) -> Scalar[dt]:
    return (a if a < c else c) if a < b else (b if b < c else c)


# min( a, b, c, d, ... )
def min_[dt: DType](a: Scalar[dt], b: Scalar[dt], c: Scalar[dt], d: Scalar[dt], *o: Scalar[dt]) -> Scalar[dt]:
    var v = List[Scalar[dt]]()
    v.append(a if a < b else b)
    v.append(c if c < d else d)
    for x in o:
        v.append(x)
    while len(v) >= 4:
        var n = List[Scalar[dt]]()
        n.append(v[0] if v[0] < v[1] else v[1])
        n.append(v[2] if v[2] < v[3] else v[3])
        for i in range(4, len(v)):
            n.append(v[i])
        v = n^
    if len(v) == 3:
        return min_(v[0], v[1], v[2])
    return min_(v[0], v[1])


# max /////

# max( a, b )
def max_[dt: DType](a: Scalar[dt], b: Scalar[dt]) -> Scalar[dt]:
    return b if a < b else a


# max( a, b, c )
def max_[dt: DType](a: Scalar[dt], b: Scalar[dt], c: Scalar[dt]) -> Scalar[dt]:
    return (c if b < c else b) if a < b else (c if a < c else a)


# max( a, b, c, d, ... )
def max_[dt: DType](a: Scalar[dt], b: Scalar[dt], c: Scalar[dt], d: Scalar[dt], *o: Scalar[dt]) -> Scalar[dt]:
    var v = List[Scalar[dt]]()
    v.append(b if a < b else a)
    v.append(d if c < d else c)
    for x in o:
        v.append(x)
    while len(v) >= 4:
        var n = List[Scalar[dt]]()
        n.append(v[1] if v[0] < v[1] else v[0])
        n.append(v[3] if v[2] < v[3] else v[2])
        for i in range(4, len(v)):
            n.append(v[i])
        v = n^
    if len(v) == 3:
        return max_(v[0], v[1], v[2])
    return max_(v[0], v[1])


# General /////

# abs( x ) == | x |  (abs_( -0.0 ) is -0.0, as ( x < 0 ? -x : x ) gives)
def abs_[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    return -x if x < Scalar[dt](0) else x


# CEILING( x )
def CEILING[dt: DType](x: Scalar[dt]) -> Int32:
    comptime if dt.is_floating_point():
        return Int32(_cvtt32(Float64(ceil(x))))
    else:
        return Int32(_cvtt32(ceil(Float64(x))))


# sign( x )
def sign[dt: DType](x: Scalar[dt]) -> Int32:
    return Int32(1) if x >= Scalar[dt](0) else Int32(-1)


# Sign Transfer from Second Argument to First Argument
def sign[dx: DType, dy: DType](x: Scalar[dx], y: Scalar[dy]) -> Scalar[dx]:
    return abs_(x) if y >= Scalar[dy](0) else -abs_(x)


# nint( x ): Nearest int: static_cast< int >( x + ( sign( x ) * T( 0.5 ) ) )
def nint[dt: DType](x: Scalar[dt]) -> Int32:
    comptime if dt.is_floating_point():
        var s = Scalar[dt](sign(x))
        var v = x + (s * Scalar[dt](0.5))
        return Int32(_cvtt32(Float64(v)))
    else:
        # T( 0.5 ) is 0 for integer T
        return Int32(_cvtt32(Float64(x)))


# nint64( x ): Nearest int64_t
def nint64[dt: DType](x: Scalar[dt]) -> Int64:
    comptime if dt.is_floating_point():
        var s = Scalar[dt](sign(x))
        var v = x + (s * Scalar[dt](0.5))
        return Int64(_cvtt64(Float64(v)))
    else:
        return x.cast[DType.int64]()


# Mod function selector class (ModSelector< T, is_integer >::mod)
struct ModSelector[dt: DType, is_integer: Bool]:
    @staticmethod
    def mod(x: Scalar[Self.dt], y: Scalar[Self.dt]) -> Scalar[Self.dt]:
        comptime if Self.is_integer:
            # x - ( ( x / y ) * y ) with C++ truncating division
            if y == Scalar[Self.dt](0):
                return Scalar[Self.dt](0)
            var q = x // y
            comptime if Self.dt.is_signed():
                if (x % y != Scalar[Self.dt](0)) and ((x < Scalar[Self.dt](0)) != (y < Scalar[Self.dt](0))):
                    q += Scalar[Self.dt](1)
            return x - (q * y)
        else:
            # x - ( T( static_cast< SSize >( x / y ) ) * y )
            if y == Scalar[Self.dt](0):
                return Scalar[Self.dt](0)
            var q = Int64(_cvtt64(Float64(x / y))).cast[Self.dt]()
            return x - (q * y)


# x(mod y) computational modulo returning magnitude < | y | and sign of x
def mod[dt: DType](x: Scalar[dt], y: Scalar[dt]) -> Scalar[dt]:
    comptime if dt == DType.float64:
        # i(mod n) : double Arguments: n != 0.0 ? std::fmod( i, n ) : 0.0
        if y != Scalar[dt](0):
            return rebind[Scalar[dt]](external_call["fmod", Float64](rebind[Float64](x), rebind[Float64](y)))
        return Scalar[dt](0)
    else:
        return ModSelector[dt, not dt.is_floating_point()].mod(x, y)


# Power and Roots /////

# square( x ) == x^2
def square[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    return x * x


# pow_2( x ) == x^2
def pow_2[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    return x * x


# pow_3( x ) == x^3
def pow_3[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    return x * x * x


# pow_4( x ) == x^4
def pow_4[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    var t = x * x
    return t * t


# pow_5( x ) == x^5
def pow_5[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    var t = x * x
    return t * t * x


# pow_6( x ) == x^6
def pow_6[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    var t = x * x * x
    return t * t


# pow_7( x ) == x^7
def pow_7[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    var t = x * x * x
    return t * t * x


# root_4( x ) == x^(1/4): T( std::sqrt( std::sqrt( x ) ) )
def root_4[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    comptime if dt.is_floating_point():
        return sqrt(sqrt(x))
    else:
        # std::sqrt( integer ) is the double overload; T( double ) truncates
        var r = sqrt(sqrt(Float64(x)))
        return Scalar[dt](_cvtt64(r))
