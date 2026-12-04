from std.math import exp, pow

def Qv(Ta: Float64, Pa: Float64) -> Float64:
    comptime Q = 180.0
    comptime phi_salt = 0.9
    comptime Tc = 310.0
    comptime eta = 1.43e-6
    comptime p = 1.013e5
    comptime rgasa = 287.04
    comptime rgasv = 461.0
    comptime cva = 719.0
    comptime cpa = cva + rgasa
    var Pc = phi_salt * pvstar(Tc)
    var L = Le(310.0)
    return eta * Q * (cpa * (Tc - Ta) + L * rgasa / (p * rgasv) * (Pc - Pa))
