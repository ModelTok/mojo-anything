def find_eqvar_Rf(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    comptime Q = 180.0
    comptime phi_salt = 0.9
    comptime Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    comptime r = 124.0
    comptime Za = 60.6 / 17.4
    comptime Za_bar = 60.6 / 11.6
    var Pa = RH * pvstar(Ta)
    comptime Rs = 0.0387
    comptime phi = 0.84
    var ZsRs = Zs(Rs)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)
    var m = (Pc - Pa) / (ZsRs + Za)
    var Ts: Float64 = 0.0
    var SolFla: Int = 0
    var Ts_lo = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var Ts_hi = max(Tc, Ta) + Rs * abs(m)
    def fTs(Ts: Float64) raises -> Float64:
        return (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - Ts) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, fTs, Ts_lo, Ts_hi)
    var Tf: Float64 = 0.0
    var Tf_lo = max(0.0, min(Tc, Ta) - Rs * abs(m_bar))
    var Tf_hi = max(Tc, Ta) + Rs * abs(m_bar)
    def fTf(Tf: Float64) raises -> Float64:
        return (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) / (ZsRs + Za_bar) - (Tc - Tf) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Tf, fTf, Tf_lo, Tf_hi)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var Rf: Float64
    if flux1 <= 0.0:
        Rf = inf
    elif flux2 <= 0.0:
        var Ts_bar = Tc - (Q - Qv(Ta, Pa)) * Rs / phi + (1.0 / phi - 1.0) * (Tc - Ts)
        def fTf2(Tf: Float64) raises -> Float64:
            return (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) * (Tf - Ta) / ((ZsRs + Za_bar) * (Tf - Ta) + r * Ra_bar(Tf, Ta) * (Ts_bar - Tf)) - (Tc - Ts_bar) / Rs
        SolveRoot(state, tol, maxIter, SolFla, Tf, fTf2, Ta, Ts_bar)
        Rf = Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
    else:
        Rf = 0.0
    return Rf
