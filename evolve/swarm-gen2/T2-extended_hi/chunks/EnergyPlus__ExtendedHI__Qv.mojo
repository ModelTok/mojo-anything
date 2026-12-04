from std.math import exp, pow

def Qv(Ta: Float64, Pa: Float64) raises -> Float64:
    var Pc = 0.9 * pvstar(310.0)
    var L = Le(310.0)
    return 1.43e-6 * 180.0 * (1006.04 * (310.0 - Ta) + L * 287.04 / (1.013e5 * 461.0) * (Pc - Pa))
