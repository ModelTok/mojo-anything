def find_eqvar_rs(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    comptime Q = 180.0
    comptime phi_salt = 0.9
    comptime Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    comptime Za = 60.6 / 17.4
    comptime Za_bar = 60.6 / 11.6
    comptime Za_un = 60.6 / 12.3
    var Pa = RH * pvstar(Ta)
    comptime phi = 0.84
    var Rs = 0.0387
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + Za)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)
    var Ts: Float64
    var SolFla: Int
    var Ts_lo = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var Ts_hi = max(Tc, Ta) + Rs * abs(m)
    var Ta_c = Ta
    var Pc_c = Pc
    var Pa_c = Pa
    var ZsRs_c = ZsRs
    var Rs_c = Rs
    var f1 = def(Ts: Float64) raises -> Float64:
        return (Ts - Ta_c) / Ra(Ts, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za) - (Tc - Ts) / Rs_c
    SolveRoot(state, tol, maxIter, SolFla, Ts, f1, Ts_lo, Ts_hi)
    var Tf: Float64
    var Tf_lo = max(0.0, min(Tc, Ta) - Rs * abs(m_bar))
    var Tf_hi = max(Tc, Ta) + Rs * abs(m_bar)
    var Za_bar_c = Za_bar
    var f2 = def(Tf: Float64) raises -> Float64:
        return (Tf - Ta_c) / Ra_bar(Tf, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za_bar_c) - (Tc - Tf) / Rs_c
    SolveRoot(state, tol, maxIter, SolFla, Tf, f2, Tf_lo, Tf_hi)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux1 > 0 and flux2 > 0:
        if flux3 < 0.0:
            var Za_un_c = Za_un
            var f3 = def(Ts: Float64) raises -> Float64:
                return (Ts - Ta_c) / Ra_un(Ts, Ta_c) + (Pc_c - Pa_c) / (Zs((Tc - Ts) / (Q - Qv(Ta_c, Pa_c))) + Za_un_c) - (Q - Qv(Ta_c, Pa_c))
            SolveRoot(state, tol, maxIter, SolFla, Ts, f3, 0.0, Tc)
            Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
            ZsRs = Zs(Rs)
            var Ps = Pc - (Pc - Pa) * ZsRs / (ZsRs + Za_un)
            if Ps > phi_salt * pvstar(Ts):
                var f4 = def(Ts: Float64) raises -> Float64:
                    return (Ts - Ta_c) / Ra_un(Ts, Ta_c) + (phi_salt * pvstar(Ts) - Pa_c) / Za_un_c - (Q - Qv(Ta_c, Pa_c))
                SolveRoot(state, tol, maxIter, SolFla, Ts, f4, 0.0, Tc)
                Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        else:
            Rs = 0.0
    return Rs
