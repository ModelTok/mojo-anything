from std.math import abs

def find_eqvar_phi(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    comptime Q = 180.0
    comptime phi_salt = 0.9
    comptime Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    comptime Za = 60.6 / 17.4
    var phi = 0.84
    var Pa = RH * pvstar(Ta)
    comptime Rs = 0.0387
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + Za)
    var Ts: Float64
    var SolFla: Int
    fn f(x: Float64) raises -> Float64:
        return (x - Ta) / Ra(x, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - x) / Rs
    var lo = Tc if Tc < Ta else Ta
    lo = lo - Rs * abs(m)
    if lo < 0.0:
        lo = 0.0
    var hi = Tc if Tc > Ta else Ta
    hi = hi + Rs * abs(m)
    SolveRoot(state, tol, maxIter, SolFla, Ts, f, lo, hi)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    if flux1 <= 0.0:
        phi = 1.0 - (Q - Qv(Ta, Pa)) * Rs / (Tc - Ts)
    return phi
