def find_eqvar_name_and_value(mut state: EnergyPlusData, Ta: Float64, RH: Float64, mut varname: EqvarName) raises -> Float64:
    comptime M = 83.6
    comptime H = 1.69
    var A = 0.202 * pow(M, 0.425) * pow(H, 0.725)
    comptime cpc = 3492.0
    var C = M * cpc / A
    comptime Q = 180.0
    comptime phi_salt = 0.9
    comptime Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    comptime r = 124.0
    comptime Za = 60.6 / 17.4
    comptime Za_bar = 60.6 / 11.6
    comptime Za_un = 60.6 / 12.3
    var Pa = RH * pvstar(Ta)
    var Rs = 0.0387
    var phi = 0.84
    var dTcdt = 0.0
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + Za)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)
    var SolFla = 0
    var Ts = 0.0
    var Ta_c = Ta
    var Pc_c = Pc
    var Pa_c = Pa
    var ZsRs_c = ZsRs
    var Rs_c = Rs
    var f1 = def(Ts: Float64) raises -> Float64:
        return (Ts - Ta_c) / Ra(Ts, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za) - (Tc - Ts) / Rs_c
    SolveRoot(state, tol, maxIter, SolFla, Ts, f1, max(0.0, min(Tc, Ta) - Rs * abs(m)), max(Tc, Ta) + Rs * abs(m))
    var Tf = 0.0
    var Za_bar_c = Za_bar
    var f2 = def(Tf: Float64) raises -> Float64:
        return (Tf - Ta_c) / Ra_bar(Tf, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za_bar_c) - (Tc - Tf) / Rs_c
    SolveRoot(state, tol, maxIter, SolFla, Tf, f2, max(0.0, min(Tc, Ta) - Rs * abs(m_bar)), max(Tc, Ta) + Rs * abs(m_bar))
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var Rf = 0.0
    if flux1 <= 0.0:
        varname = EqvarName.Phi
        phi = 1.0 - (Q - Qv(Ta, Pa)) * Rs / (Tc - Ts)
        return phi
    if flux2 <= 0.0:
        varname = EqvarName.Rf
        var Ts_bar = Tc - (Q - Qv(Ta, Pa)) * Rs / phi + (1.0 / phi - 1.0) * (Tc - Ts)
        var Ts_bar_c = Ts_bar
        var r_c = r
        var f3 = def(Tf: Float64) raises -> Float64:
            return (Tf - Ta_c) / Ra_bar(Tf, Ta_c) + (Pc_c - Pa_c) * (Tf - Ta_c) / ((ZsRs_c + Za_bar_c) * (Tf - Ta_c) + r_c * Ra_bar(Tf, Ta_c) * (Ts_bar_c - Tf)) - (Tc - Ts_bar_c) / Rs_c
        SolveRoot(state, tol, maxIter, SolFla, Tf, f3, Ta, Ts_bar)
        Rf = Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
        return Rf
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux3 < 0.0:
        varname = EqvarName.Rs
        var Za_un_c = Za_un
        var f4 = def(Ts: Float64) raises -> Float64:
            return (Ts - Ta_c) / Ra_un(Ts, Ta_c) + (Pc_c - Pa_c) / (Zs((Tc - Ts) / (Q - Qv(Ta_c, Pa_c))) + Za_un_c) - (Q - Qv(Ta_c, Pa_c))
        SolveRoot(state, tol, maxIter, SolFla, Ts, f4, 0.0, Tc)
        Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        ZsRs = Zs(Rs)
        var Ps = Pc - (Pc - Pa) * ZsRs / (ZsRs + Za_un)
        if Ps > phi_salt * pvstar(Ts):
            var f5 = def(Ts: Float64) raises -> Float64:
                return (Ts - Ta_c) / Ra_un(Ts, Ta_c) + (phi_salt * pvstar(Ts) - Pa_c) / Za_un_c - (Q - Qv(Ta_c, Pa_c))
            SolveRoot(state, tol, maxIter, SolFla, Ts, f5, 0.0, Tc)
            Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        return Rs
    varname = EqvarName.DTcdt
    Rs = 0.0
    dTcdt = (1.0 / C) * flux3
    return dTcdt
