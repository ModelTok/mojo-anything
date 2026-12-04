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
def ep_VB_SLAT_RADIUS_RATIO(p_W: Float64, p_C: Float64) abi("C") -> Float64:
    if p_C <= 0.0 or p_W <= 0.0:
        return 0.0
    var CX: Float64 = p_C
    var tmp: Float64 = p_W / 2.001
    if tmp < CX:
        CX = tmp
    return 2.0 * p_W * CX / (CX * CX - p_W * p_W / 4.0)
