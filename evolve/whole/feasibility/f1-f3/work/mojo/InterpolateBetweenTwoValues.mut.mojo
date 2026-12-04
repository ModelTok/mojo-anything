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
def ep_InterpolateBetweenTwoValues(p_X: Float64, p_X0: Float64, p_X1: Float64, p_F0: Float64, p_F1: Float64) abi("C") -> Float64:
    var InterpResult: Float64
    InterpResult = p_F0 - ((p_X - p_X0) / (p_X1 - p_X0)) * (p_F1 - p_F0)
    return InterpResult
