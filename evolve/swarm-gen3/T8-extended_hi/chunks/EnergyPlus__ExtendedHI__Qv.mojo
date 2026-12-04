from std.math import pow, exp

def Qv(Ta: Float64, Pa: Float64) raises -> Float64:
    var Q = 180.0
    var phi_salt = 0.9
    var Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var eta = 1.43e-6
    var L = Le(310.0)
    var p = 1.013e5
    var rgasa = 287.04
    var rgasv = 461.0
    var cva = 719.0
    var cpa = cva + rgasa
    return eta * Q * (cpa * (Tc - Ta) + L * rgasa / (p * rgasv) * (Pc - Pa))
