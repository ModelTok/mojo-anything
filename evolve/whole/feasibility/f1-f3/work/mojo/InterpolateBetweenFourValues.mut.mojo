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
def ep_InterpolateBetweenFourValues(p_X: Float64, p_Y: Float64, p_X1: Float64, p_X2: Float64, p_Y1: Float64, p_Y2: Float64, p_Fx1y1: Float64, p_Fx1y2: Float64, p_Fx2y1: Float64, p_Fx2y2: Float64) abi("C") -> Float64:
    var InterpResult: Float64
    InterpResult = (p_Fx1y1 / ((p_X2 - p_X1) * (p_Y2 - p_Y1))) * (p_X2 - p_X) * (p_Y2 - p_Y) - (p_Fx2y1 / ((p_X2 - p_X1) * (p_Y2 - p_Y1))) * (p_X - p_X1) * (p_Y2 - p_Y) + (p_Fx1y2 / ((p_X2 - p_X1) * (p_Y2 - p_Y1))) * (p_X2 - p_X) * (p_Y - p_Y1) + (p_Fx2y2 / ((p_X2 - p_X1) * (p_Y2 - p_Y1))) * (p_X - p_X1) * (p_Y - p_Y1)
    return InterpResult
