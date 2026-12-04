# TypeTraits: Type Traits (ObjexxFCL/TypeTraits.hh)
#
# The primary template and its specializations become one parametric struct whose members
# pick the specialization's value with `comptime if` on the element type. Types map as
# char/signed char -> Int8, unsigned char -> UInt8, bool -> Bool, short -> Int16,
# unsigned short -> UInt16, int -> Int and Int32, unsigned int -> UInt32, long -> Int64,
# unsigned long -> UInt and UInt64, long long -> Int64, float -> Float32, double -> Float64.
# long double and std::complex have no Mojo element type here and are not ported.
#
# Build macros become comptime Bools with EnergyPlus's release values:
#   OBJEXXFCL_ARRAY_INIT        (not defined)
#   OBJEXXFCL_ARRAY_INIT_DEBUG  (defined only in Debug builds)
#   OBJEXXFCL_TYPETRAITS_EXTRA_PRECISION (not defined)

comptime OBJEXXFCL_ARRAY_INIT: Bool = False
comptime OBJEXXFCL_ARRAY_INIT_DEBUG: Bool = False
comptime OBJEXXFCL_TYPETRAITS_EXTRA_PRECISION: Bool = False

comptime ElementType = Copyable & Defaultable & Deinitable


struct TypeTraits[T: ElementType]:
    comptime traits_type = Self.T

    # Field width
    comptime width: Int = (
        1 if (Self.T == Int8 or Self.T == UInt8) else (
            2 if Self.T == Bool else (
                7 if (Self.T == Int16 or Self.T == UInt16) else (
                    12 if (Self.T == Int or Self.T == Int32 or Self.T == UInt32) else (
                        23 if (Self.T == Int64 or Self.T == UInt or Self.T == UInt64) else (
                            15 if Self.T == Float32 else (23 if Self.T == Float64 else 0)
                        )
                    )
                )
            )
        )
    )
    comptime iwidth: Int = Self.width

    # Precision
    comptime precision: Int = (
        (9 if OBJEXXFCL_TYPETRAITS_EXTRA_PRECISION else 8) if Self.T == Float32 else (
            (17 if OBJEXXFCL_TYPETRAITS_EXTRA_PRECISION else 16) if Self.T == Float64 else 0
        )
    )

    # Initial Value
    @staticmethod
    def initial_value() -> Self.T:
        return Self.T()  # Use default constructor

    # Debug Value
    @staticmethod
    def debug_value() -> Self.T:
        comptime if Self.T == Float64:
            var v = Float64(from_bits=UInt64(0x7FF4000000000000))  # signaling_NaN()
            return rebind[Self.T](v).copy()
        elif Self.T == Float32:
            var v = Float32(from_bits=UInt32(0x7FA00000))  # signaling_NaN()
            return rebind[Self.T](v).copy()
        elif Self.T == Bool:
            var v = True  # numeric_limits< bool >::max()
            return rebind[Self.T](v).copy()
        elif Self.T == Int:
            var v = Int(Int32.MAX)  # numeric_limits< int >::max()
            return rebind[Self.T](v).copy()
        elif Self.T == Int8 or Self.T == Int16 or Self.T == Int32 or Self.T == Int64 or Self.T == UInt8 or Self.T == UInt16 or Self.T == UInt32 or Self.T == UInt64 or Self.T == UInt:
            return _cast[Self.T, UInt64](_max_bits[Self.T]())
        else:
            return Self.T()  # Use default constructor

    # Initial Array Value
    @staticmethod
    def initial_array_value() -> Self.T:
        comptime if OBJEXXFCL_ARRAY_INIT_DEBUG:
            return Self.debug_value()
        else:
            return Self.initial_value()


# numeric_limits< T >::max() of a fixed-width integer type, as its bits
def _max_bits[T: AnyType]() -> UInt64:
    comptime if T == Int8:
        return 0x7F
    elif T == Int16:
        return 0x7FFF
    elif T == Int32:
        return 0x7FFFFFFF
    elif T == Int64:
        return 0x7FFFFFFFFFFFFFFF
    elif T == UInt8:
        return 0xFF
    elif T == UInt16:
        return 0xFFFF
    elif T == UInt32:
        return 0xFFFFFFFF
    else:
        return 0xFFFFFFFFFFFFFFFF


# C++ functional cast T( u ) / static_cast< T >( u ) between element types: the mapping of a
# language conversion, not an ObjexxFCL function. Integers go through Int (64-bit, two's
# complement wrap on narrowing, as g++ does), floats through Float64 (exact for Float32),
# and float -> integer truncates toward zero (cvttsd2si) with out-of-range and NaN giving
# the integer indefinite value, as x86-64 does. Same-type casts copy.
def _cast[T: ElementType, U: ElementType](u: U) -> T:
    comptime if T == U:
        return rebind[T](u).copy()
    elif U == Float64 or U == Float32:
        var x: Float64
        comptime if U == Float64:
            x = rebind[Float64](u)
        else:
            x = Float64(rebind[Float32](u))
        return _cast_from_float64[T](x)
    elif U == Bool:
        var i = 1 if rebind[Bool](u) else 0
        return _cast_from_int[T](i)
    else:
        return _cast_from_int[T](_to_int[U](u))


def _to_int[U: ElementType](u: U) -> Int:
    comptime if U == Int:
        return rebind[Int](u)
    elif U == Int8:
        return Int(rebind[Int8](u))
    elif U == Int16:
        return Int(rebind[Int16](u))
    elif U == Int32:
        return Int(rebind[Int32](u))
    elif U == Int64:
        return Int(rebind[Int64](u))
    elif U == UInt8:
        return Int(rebind[UInt8](u))
    elif U == UInt16:
        return Int(rebind[UInt16](u))
    elif U == UInt32:
        return Int(rebind[UInt32](u))
    elif U == UInt64:
        return Int(rebind[UInt64](u))
    elif U == UInt:
        return Int(rebind[UInt](u))
    else:
        comptime assert False, "objexx._cast: unsupported source element type"


def _cast_from_int[T: ElementType](i: Int) -> T:
    comptime if T == Int:
        return rebind[T](i).copy()
    elif T == Float64:
        var v = Float64(i)
        return rebind[T](v).copy()
    elif T == Float32:
        var v = Float32(i)
        return rebind[T](v).copy()
    elif T == Bool:
        var v = i != 0
        return rebind[T](v).copy()
    else:
        return _cast_int_bits[T](i)


def _cast_int_bits[T: ElementType](i: Int) -> T:
    var w = Int64(i)
    comptime if T == Int8:
        var v = w.cast[DType.int8]()
        return rebind[T](v).copy()
    elif T == Int16:
        var v = w.cast[DType.int16]()
        return rebind[T](v).copy()
    elif T == Int32:
        var v = w.cast[DType.int32]()
        return rebind[T](v).copy()
    elif T == Int64:
        return rebind[T](w).copy()
    elif T == UInt8:
        var v = w.cast[DType.uint8]()
        return rebind[T](v).copy()
    elif T == UInt16:
        var v = w.cast[DType.uint16]()
        return rebind[T](v).copy()
    elif T == UInt32:
        var v = w.cast[DType.uint32]()
        return rebind[T](v).copy()
    elif T == UInt64:
        var v = w.cast[DType.uint64]()
        return rebind[T](v).copy()
    elif T == UInt:
        var v = UInt(w.cast[DType.uint64]())
        return rebind[T](v).copy()
    else:
        comptime assert False, "objexx._cast: unsupported target element type"


# Truncating float -> int conversion as x86-64 cvttsd2si does it: NaN and out-of-range
# values give the "integer indefinite" (the minimum value of the target width).
def _cvtt32(x: Float64) -> Int:
    if x > -2147483649.0 and x < 2147483648.0:
        return Int(x)
    return -2147483648


def _cvtt64(x: Float64) -> Int:
    if x >= -9223372036854775808.0 and x < 9223372036854775808.0:
        return Int(x)
    return Int.MIN


def _cast_from_float64[T: ElementType](x: Float64) -> T:
    comptime if T == Float64:
        return rebind[T](x).copy()
    elif T == Float32:
        var v = Float32(x)
        return rebind[T](v).copy()
    elif T == Bool:
        var v = x != 0.0
        return rebind[T](v).copy()
    elif T == Int64 or T == Int or T == UInt64 or T == UInt:
        return _cast_from_int[T](_cvtt64(x))
    else:
        return _cast_from_int[T](_cvtt32(x))


# std::is_arithmetic< T > (and std::is_scalar for these element types): integers, floats, bool
def _is_arithmetic[T: AnyType]() -> Bool:
    return (
        T == Bool
        or T == Int
        or T == UInt
        or T == Int8
        or T == Int16
        or T == Int32
        or T == Int64
        or T == UInt8
        or T == UInt16
        or T == UInt32
        or T == UInt64
        or T == Float32
        or T == Float64
    )


# a == b for element types (the C++ uses T::operator==): arithmetic types and String
def _equal[T: ElementType](a: T, b: T) -> Bool:
    comptime if T == Float64:
        return rebind[Float64](a) == rebind[Float64](b)
    elif T == Float32:
        return rebind[Float32](a) == rebind[Float32](b)
    elif T == Bool:
        return rebind[Bool](a) == rebind[Bool](b)
    elif T == String:
        return rebind[String](a) == rebind[String](b)
    else:
        return _to_int[T](a) == _to_int[T](b)
