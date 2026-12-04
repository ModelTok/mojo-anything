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
def ep_F7(p_X: Float64, p_A0: Float64, p_A1: Float64, p_A2: Float64, p_A3: Float64, p_A4: Float64, p_A5: Float64, p_A6: Float64) abi("C") -> Float64:
    return (p_A0 + p_X * (p_A1 + p_X * (p_A2 + p_X * (p_A3 + p_X * (p_A4 + p_X * (p_A5 + p_X * p_A6)))))) / 1.0E10
