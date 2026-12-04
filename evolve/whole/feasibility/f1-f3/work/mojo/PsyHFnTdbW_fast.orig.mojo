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
def ep_PsyHFnTdbW_fast(p_TDB: Float64, p_dW: Float64) abi("C") -> Float64:
    return 1.00484e3 * p_TDB + p_dW * (2.50094e6 + 1.85895e3 * p_TDB)
