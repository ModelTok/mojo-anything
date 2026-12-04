from std.math import sqrt, exp, pow, abs

def find_eqvar_phi(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    var Pc = 0.9 * pvstar(310.0)
    var Pa = RH * pvstar(Ta)
    var ZsRs = Zs(0.0387)
    var m = (Pc - Pa) / (ZsRs + 60.6 / 17.4)
    var Ts: Float64
    var SolFla: Int
    var lo = max(0.0, min(310.0, Ta) - 0.0387 * abs(m))
    var hi = max(310.0, Ta) + 0.0387 * abs(m)
    SolveRoot(state, tol, maxIter, SolFla, Ts, lambda (Ts: Float64) -> Float64: (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + 60.6 / 17.4) - (310.0 - Ts) / 0.0387, lo, hi)
    var phi = 0.84
    var flux1 = 180.0 - Qv(Ta, Pa) - (1.0 - phi) * (310.0 - Ts) / 0.0387
    if flux1 <= 0.0:
        phi = 1.0 - (180.0 - Qv(Ta, Pa)) * 0.0387 / (310.0 - Ts)
    return phi
