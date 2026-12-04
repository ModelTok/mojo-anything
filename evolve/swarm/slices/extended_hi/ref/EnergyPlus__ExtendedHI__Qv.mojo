def Qv(Ta: Float64, Pa: Float64) raises -> Float64:
    var Q: Float64 = 180.0
    var phi_salt: Float64 = 0.9
    var Tc: Float64 = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var eta: Float64 = 1.43e-6
    var L = Le(310.0)
    var p: Float64 = 1.013e5
    var rgasa: Float64 = 287.04
    var rgasv: Float64 = 461.0
    var cva: Float64 = 719.0
    var cpa = cva + rgasa
    return eta * Q * (cpa * (Tc - Ta) + L * rgasa / (p * rgasv) * (Pc - Pa))
