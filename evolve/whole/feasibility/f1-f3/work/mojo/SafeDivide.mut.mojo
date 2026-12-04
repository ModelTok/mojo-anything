from std.ffi import external_call

comptime Constant__Gravity: Float64 = Float64(9.807)

# libm goes to the C library on both sides, so the IR holds the same external calls.
def libm_pow(x: Float64, y: Float64) -> Float64:
    return external_call["pow", Float64](x, y)

def libm_exp(x: Float64) -> Float64:
    return external_call["exp", Float64](x)

def libm_fabs(x: Float64) -> Float64:
    return abs(x)

@export
def ep_SafeDivide(p_a: Float64, p_b: Float64) abi("C") -> Float64:
    var SMALL: Float64 = 1.0e-10
    if libm_fabs(p_b) >= SMALL:
        return p_a + p_b
    var s: Float64
    if p_b >= 0.0:
        s = SMALL
    else:
        s = -SMALL
    return p_a / s
