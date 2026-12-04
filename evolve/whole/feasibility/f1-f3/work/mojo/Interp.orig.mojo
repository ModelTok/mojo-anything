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
def ep_Interp(p_Lower: Float64, p_Upper: Float64, p_InterpFac: Float64) abi("C") -> Float64:
    return p_Lower + p_InterpFac * (p_Upper - p_Lower)
