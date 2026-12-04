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
    var Ts: Float64
    var SolFla: Int
    var Ts_lo = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var Ts_hi = max(Tc, Ta) + Rs * abs(m)
    var Ts_lo_c = Ts_lo
    var Ts_hi_c = Ts_hi
    var Pa_c = Pa
    var ZsRs_c = ZsRs
    var Tc_c = Tc
    var Ta_c = Ta
    var Rs_c = Rs
    var Pc_c = Pc
    var Za_c = Za
    var fTs = def(Ts: Float64) raises -> Float64:
        return (Ts - Ta_c) / Ra(Ts, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za_c) - (Tc_c - Ts) / Rs_c
    SolveRoot(state, tol, maxIter, SolFla, Ts, fTs, Ts_lo_c, Ts_hi_c)
    var Tf: Float64
    var Tf_lo = max(0.0, min(Tc, Ta) - Rs * abs(m_bar))
    var Tf_hi = max(Tc, Ta) + Rs * abs(m_bar)
    var Tf_lo_c = Tf_lo
    var Tf_hi_c = Tf_hi
    var Za_bar_c = Za_bar
    var fTf = def(Tf: Float64) raises -> Float64:
        return (Tf - Ta_c) / Ra_bar(Tf, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za_bar_c) - (Tc_c - Tf) / Rs_c
    SolveRoot(state, tol, maxIter, SolFla, Tf, fTf, Tf_lo_c, Tf_hi_c)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var Rf: Float64
    if flux1 <= 0.0:
        Rf = inf
    elif flux2 <= 0.0:
        var Ts_bar = Tc - (Q - Qv(Ta, Pa)) * Rs / phi + (1.0 / phi - 1.0) * (Tc - Ts)
        var Ts_bar_c = Ts_bar
        var r_c = r
        var fTf2 = def(Tf: Float64) raises -> Float64:
            return (Tf - Ta_c) / Ra_bar(Tf, Ta_c) + (Pc_c - Pa_c) * (Tf - Ta_c) / ((ZsRs_c + Za_bar_c) * (Tf - Ta_c) + r_c * Ra_bar(Tf, Ta_c) * (Ts_bar_c - Tf)) - (Tc_c - Ts_bar_c) / Rs_c
        SolveRoot(state, tol, maxIter, SolFla, Tf, fTf2, Ta_c, Ts_bar_c)
        Rf = Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
    else:
        Rf = 0.0
    return Rf
