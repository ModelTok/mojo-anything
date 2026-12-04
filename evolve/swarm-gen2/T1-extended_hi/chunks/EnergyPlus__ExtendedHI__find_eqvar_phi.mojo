from std.math import abs, exp, max, min, pow

def find_eqvar_phi(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    var Pc = 0.9 * pvstar(310.0)
    var phi = 0.84
    var Pa = RH * pvstar(Ta)
    var ZsRs = Zs(0.0387)
    var Za = 60.6 / 17.4
    var m = (Pc - Pa) / (ZsRs + Za)
    var Ts = Float64(0.0)
    var SolFla = 0
    def f(Ts: Float64) raises -> Float64:
        return (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + Za) - (310.0 - Ts) / 0.0387
    SolveRoot(state, tol, maxIter, SolFla, Ts, f, max(0.0, min(310.0, Ta) - 0.0387 * abs(m)), max(310.0, Ta) + 0.0387 * abs(m))
    var flux1 = 180.0 - Qv(Ta, Pa) - (1.0 - phi) * (310.0 - Ts) / 0.0387
    if flux1 <= 0.0:
        phi = 1.0 - (180.0 - Qv(Ta, Pa)) * 0.0387 / (310.0 - Ts)
    return phi
