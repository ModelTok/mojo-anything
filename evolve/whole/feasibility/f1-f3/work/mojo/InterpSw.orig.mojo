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
def ep_InterpSw(p_SwitchFac: Float64, p_A: Float64, p_B: Float64) abi("C") -> Float64:
    var locSwitchFac: Float64 = p_SwitchFac
    if locSwitchFac < 0.0:
        locSwitchFac = 0.0
    elif locSwitchFac > 1.0:
        locSwitchFac = 1.0
    return (1.0 - locSwitchFac) * p_A + locSwitchFac * p_B
