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
def ep_FRA(p_TM: Float64, p_T: Float64, p_DT: Float64, p_AK: Float64, p_BK: Float64, p_CK: Float64, p_ACP: Float64, p_BCP: Float64, p_CCP: Float64, p_AVISC: Float64, p_BVISC: Float64, p_CVISC: Float64, p_RHOGAS: Float64) abi("C") -> Float64:
    var Z: Float64 = 1.0
    var K: Float64 = p_AK + p_BK * p_TM + p_CK * p_TM * p_TM
    var CP: Float64 = p_ACP + p_BCP * p_TM + p_BCP * p_TM * p_TM
    var VISC: Float64 = p_AVISC + p_BVISC * p_TM + p_BVISC * p_TM * p_TM

    return (Constant__Gravity * p_RHOGAS * p_RHOGAS * p_DT * p_T * p_T * p_T * CP) / (VISC * K * p_TM * Z * Z)
