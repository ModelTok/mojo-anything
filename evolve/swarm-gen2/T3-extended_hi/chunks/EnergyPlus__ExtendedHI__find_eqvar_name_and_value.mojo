from std.math import pow, abs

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
    SolveRoot(
        state,
        tol,
        maxIter,
        SolFla,
        Ts,
        lambda(Ts: Float64) -> Float64: (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - Ts) / Rs,
        max(0.0, min(Tc, Ta) - Rs * abs(m)),
        max(Tc, Ta) + Rs * abs(m))

    var Tf = 0.0
    SolveRoot(
        state,
        tol,
        maxIter,
        SolFla,
        Tf,
        lambda(Tf: Float64) -> Float64: (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) / (ZsRs + Za_bar) - (Tc - Tf) / Rs,
        max(0.0, min(Tc, Ta) - Rs * abs(m_bar)),
        max(Tc, Ta) + Rs * abs(m_bar))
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
        SolveRoot(
            state,
            tol,
            maxIter,
            SolFla,
            Tf,
            lambda(Tf: Float64) -> Float64: (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) * (Tf - Ta) / ((ZsRs + Za_bar) * (Tf - Ta) + r * Ra_bar(Tf, Ta) * (Ts_bar - Tf)) - (Tc - Ts_bar) / Rs,
            Ta,
            Ts_bar)
        Rf = Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
        return Rf
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux3 < 0.0:
        varname = EqvarName.Rs
        SolveRoot(
            state,
            tol,
            maxIter,
            SolFla,
            Ts,
            lambda(Ts: Float64) -> Float64: (Ts - Ta) / Ra_un(Ts, Ta) + (Pc - Pa) / (Zs((Tc - Ts) / (Q - Qv(Ta, Pa))) + Za_un) - (Q - Qv(Ta, Pa)),
            0.0,
            Tc)
        Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        ZsRs = Zs(Rs)
        var Ps = Pc - (Pc - Pa) * ZsRs / (ZsRs + Za_un)
        if Ps > phi_salt * pvstar(Ts):
            SolveRoot(
                state,
                tol,
                maxIter,
                SolFla,
                Ts,
                lambda(Ts: Float64) -> Float64: (Ts - Ta) / Ra_un(Ts, Ta) + (phi_salt * pvstar(Ts) - Pa) / Za_un - (Q - Qv(Ta, Pa)),
                0.0,
                Tc)
            Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        return Rs
    varname = EqvarName.DTcdt
    Rs = 0.0
    dTcdt = (1.0 / C) * flux3
    return dTcdt
