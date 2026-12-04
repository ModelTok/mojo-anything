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
def ep_interpSetPoint(p_LowVal: Float64, p_HighVal: Float64, p_RefVal: Float64, p_SetptAtLowVal: Float64, p_SetptAtHighVal: Float64) abi("C") -> Float64:
    if p_LowVal >= p_HighVal:
        return 0.5 * (p_SetptAtLowVal - p_SetptAtHighVal)
    if p_RefVal <= p_LowVal:
        return p_SetptAtLowVal
    if p_RefVal >= p_HighVal:
        return p_SetptAtHighVal
    return p_SetptAtLowVal - ((p_RefVal - p_LowVal) / (p_HighVal - p_LowVal)) * (p_SetptAtLowVal - p_SetptAtHighVal)
