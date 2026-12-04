def find_eqvar_dTcdt(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    comptime M = 83.6
    comptime H = 1.69
    var A = 0.202 * pow(M, 0.425) * pow(H, 0.725)
    comptime cpc = 3492.0
    var C = M * cpc / A
    comptime Q = 180.0
    comptime phi_salt = 0.9
    comptime Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    comptime Za = 60.6 / 17.4
    comptime Za_bar = 60.6 / 11.6
    comptime Za_un = 60.6 / 12.3
    var dTcdt = 0.0
    var Pa = RH * pvstar(Ta)
    comptime Rs = 0.0387
    var ZsRs = Zs(Rs)
    comptime phi = 0.84
    var m = (Pc - Pa) / (ZsRs + Za)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)
    var Ts: Float64
    var SolFla: Int
    var Ta_c = Ta
    var Pc_c = Pc
    var Pa_c = Pa
    var ZsRs_c = ZsRs
    var f1 = def(Ts: Float64) raises -> Float64:
        return (Ts - Ta_c) / Ra(Ts, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za) - (Tc - Ts) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, f1, max(0.0, min(Tc, Ta) - Rs * abs(m)), max(Tc, Ta) + Rs * abs(m))
    var Tf: Float64
    var Za_bar_c = Za_bar
    var f2 = def(Tf: Float64) raises -> Float64:
        return (Tf - Ta_c) / Ra_bar(Tf, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za_bar_c) - (Tc - Tf) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Tf, f2, max(0.0, min(Tc, Ta) - Rs * abs(m_bar)), max(Tc, Ta) + Rs * abs(m_bar))
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux1 > 0.0 and flux2 > 0.0 and flux3 >= 0.0:
        dTcdt = (1.0 / C) * flux3
    return dTcdt
