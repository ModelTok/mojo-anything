def find_eqvar_phi(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    var Q: Float64 = 180.0
    var phi_salt: Float64 = 0.9
    var Tc: Float64 = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var Za = Float64(60.6) / Float64(17.4)

    var phi: Float64 = 0.84
    var Pa = RH * pvstar(Ta)
    var Rs: Float64 = 0.0387
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + Za)
    var Ts: Float64 = 0.0
    var SolFla = 0

    def f(t: Float64) raises {imm} -> Float64:
        return (t - Ta) / Ra(t, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - t) / Rs

    SolveRoot(state, tol, maxIter, SolFla, Ts, f, max(0.0, min(Tc, Ta) - Rs * abs(m)), max(Tc, Ta) + Rs * abs(m))
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    if flux1 <= 0.0:
        phi = 1.0 - (Q - Qv(Ta, Pa)) * Rs / (Tc - Ts)
    return phi
