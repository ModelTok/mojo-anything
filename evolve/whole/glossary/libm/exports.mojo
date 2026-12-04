# Test-only C exports of libm.mojo, built as a shared library that test_libm.c loads next to
# the system libm. Each export is the libm function under a `mojo_` prefix; functions with
# several results get one export per result.

import libm
from libm import LongDouble


@export
def mojo_floor(x: Float64) abi("C") -> Float64:
    return libm.floor(x)


@export
def mojo_ceil(x: Float64) abi("C") -> Float64:
    return libm.ceil(x)


@export
def mojo_round(x: Float64) abi("C") -> Float64:
    return libm.round(x)


@export
def mojo_lround(x: Float64) abi("C") -> Int64:
    return libm.lround(x)


@export
def mojo_frexp_m(x: Float64) abi("C") -> Float64:
    return libm.frexp(x)[0]


@export
def mojo_frexp_e(x: Float64) abi("C") -> Int32:
    return libm.frexp(x)[1]


@export
def mojo_frexpf_m(x: Float32) abi("C") -> Float32:
    return libm.frexpf(x)[0]


@export
def mojo_frexpf_e(x: Float32) abi("C") -> Int32:
    return libm.frexpf(x)[1]


@export
def mojo_frexpl_se(se: UInt16, m: UInt64) abi("C") -> UInt16:
    return libm.frexpl(LongDouble(se, m))[0].se


@export
def mojo_frexpl_m(se: UInt16, m: UInt64) abi("C") -> UInt64:
    return libm.frexpl(LongDouble(se, m))[0].mant


@export
def mojo_frexpl_e(se: UInt16, m: UInt64) abi("C") -> Int32:
    return libm.frexpl(LongDouble(se, m))[1]


@export
def mojo_ldexp(x: Float64, e: Int32) abi("C") -> Float64:
    return libm.ldexp(x, e)


@export
def mojo_nextafter(x: Float64, y: Float64) abi("C") -> Float64:
    return libm.nextafter(x, y)


@export
def mojo_fmax(x: Float64, y: Float64) abi("C") -> Float64:
    return libm.fmax(x, y)


@export
def mojo_fmin(x: Float64, y: Float64) abi("C") -> Float64:
    return libm.fmin(x, y)


@export
def mojo_fma(x: Float64, y: Float64, z: Float64) abi("C") -> Float64:
    return libm.fma(x, y, z)


@export
def mojo_sqrt(x: Float64) abi("C") -> Float64:
    return libm.sqrt(x)


@export
def mojo_fmod(x: Float64, y: Float64) abi("C") -> Float64:
    return libm.fmod(x, y)


@export
def mojo_remainder(x: Float64, y: Float64) abi("C") -> Float64:
    return libm.remainder(x, y)


@export
def mojo_exp(x: Float64) abi("C") -> Float64:
    return libm.exp(x)


@export
def mojo_log(x: Float64) abi("C") -> Float64:
    return libm.log(x)


@export
def mojo_pow(x: Float64, y: Float64) abi("C") -> Float64:
    return libm.pow(x, y)


@export
def mojo_expm1(x: Float64) abi("C") -> Float64:
    return libm.expm1(x)


@export
def mojo_log1p(x: Float64) abi("C") -> Float64:
    return libm.log1p(x)


@export
def mojo_log10(x: Float64) abi("C") -> Float64:
    return libm.log10(x)


@export
def mojo_sin(x: Float64) abi("C") -> Float64:
    return libm.sin(x)


@export
def mojo_cos(x: Float64) abi("C") -> Float64:
    return libm.cos(x)


@export
def mojo_tan(x: Float64) abi("C") -> Float64:
    return libm.tan(x)


@export
def mojo_atan(x: Float64) abi("C") -> Float64:
    return libm.atan(x)


@export
def mojo_asin(x: Float64) abi("C") -> Float64:
    return libm.asin(x)


@export
def mojo_acos(x: Float64) abi("C") -> Float64:
    return libm.acos(x)


@export
def mojo_erf(x: Float64) abi("C") -> Float64:
    return libm.erf(x)


@export
def mojo_erfc(x: Float64) abi("C") -> Float64:
    return libm.erfc(x)


@export
def mojo_tanh(x: Float64) abi("C") -> Float64:
    return libm.tanh(x)


@export
def mojo_atan2(y: Float64, x: Float64) abi("C") -> Float64:
    return libm.atan2(y, x)


@export
def mojo_sincos_s(x: Float64) abi("C") -> Float64:
    return libm.sincos(x)[0]


@export
def mojo_sincos_c(x: Float64) abi("C") -> Float64:
    return libm.sincos(x)[1]
