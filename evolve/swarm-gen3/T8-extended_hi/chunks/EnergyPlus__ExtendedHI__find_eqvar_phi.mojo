from stdlib.math import pow, exp, abs, min, max

def find_eqvar_phi(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    var Q = 180.0
    var phi_salt = 0.9
    var Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var Za = 60.6 / 17.4
    var phi = 0.84
    var Pa = RH * pvstar(Ta)
    var Rs = 0.0387
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + Za)
    var Ts: Float64
    var SolFla: Int
    var lo = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var hi = max(Tc, Ta) + Rs * abs(m)
    var f = lambda Ts: (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - Ts) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, f, lo, hi)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    if flux1 <= 0.0:
        phi = 1.0 - (Q - Qv(Ta, Pa)) * Rs / (Tc - Ts)
    return phi
