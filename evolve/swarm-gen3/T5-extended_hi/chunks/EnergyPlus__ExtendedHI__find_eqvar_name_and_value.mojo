def find_eqvar_name_and_value(mut state: EnergyPlusData, Ta: Float64, RH: Float64, mut varname: EqvarName) raises -> Float64:
    var M: Float64 = 83.6
    var H: Float64 = 1.69
    var A: Float64 = 0.202 * pow(M, 0.425) * pow(H, 0.725)
    var cpc: Float64 = 3492.0
    var C: Float64 = M * cpc / A
    var Q: Float64 = 180.0
    var phi_salt: Float64 = 0.9
    var Tc: Float64 = 310.0
    var Pc: Float64 = phi_salt * pvstar(Tc)
    var r: Float64 = 124.0
    var Za: Float64 = 60.6 / 17.4
    var Za_bar: Float64 = 60.6 / 11.6
    var Za_un: Float64 = 60.6 / 12.3
    var Pa: Float64 = RH * pvstar(Ta)
    var Rs: Float64 = 0.0387
    var phi: Float64 = 0.84
    var dTcdt: Float64 = 0.0
    var ZsRs: Float64 = Zs(Rs)
    var m: Float64 = (Pc - Pa) / (ZsRs + Za)
    var m_bar: Float64 = (Pc - Pa) / (ZsRs + Za_bar)
    var SolFla: Int = 0
    var Ts: Float64 = 0.0
    var lo1: Float64 = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var hi1: Float64 = max(Tc, Ta) + Rs * abs(m)
    def f1(Ts: Float64) raises -> Float64:
        return (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - Ts) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, f1, lo1, hi1)
    var Tf: Float64 = 0.0
    var lo2: Float64 = max(0.0, min(Tc, Ta) - Rs * abs(m_bar))
    var hi2: Float64 = max(Tc, Ta) + Rs * abs(m_bar)
    def f2(Tf: Float64) raises -> Float64:
        return (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) / (ZsRs + Za_bar) - (Tc - Tf) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Tf, f2, lo2, hi2)
    var flux1: Float64 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2: Float64 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var Rf: Float64 = 0.0
    if flux1 <= 0.0:
        varname = EqvarName.Phi
        phi = 1.0 - (Q - Qv(Ta, Pa)) * Rs / (Tc - Ts)
        return phi
    if flux2 <= 0.0:
        varname = EqvarName.Rf
        var Ts_bar: Float64 = Tc - (Q - Qv(Ta, Pa)) * Rs / phi + (1.0 / phi - 1.0) * (Tc - Ts)
        def f3(Tf: Float64) raises -> Float64:
            return (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) * (Tf - Ta) / ((ZsRs + Za_bar) * (Tf - Ta) + r * Ra_bar(Tf, Ta) * (Ts_bar - Tf)) - (Tc - Ts_bar) / Rs
        SolveRoot(state, tol, maxIter, SolFla, Tf, f3, Ta, Ts_bar)
        Rf = Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
        return Rf
    var flux3: Float64 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux3 < 0.0:
        varname = EqvarName.Rs
        def f4(Ts: Float64) raises -> Float64:
            return (Ts - Ta) / Ra_un(Ts, Ta) + (Pc - Pa) / (Zs((Tc - Ts) / (Q - Qv(Ta, Pa))) + Za_un) - (Q - Qv(Ta, Pa))
        SolveRoot(state, tol, maxIter, SolFla, Ts, f4, 0.0, Tc)
        Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        ZsRs = Zs(Rs)
        var Ps: Float64 = Pc - (Pc - Pa) * ZsRs / (ZsRs + Za_un)
        if Ps > phi_salt * pvstar(Ts):
            def f5(Ts: Float64) raises -> Float64:
                return (Ts - Ta) / Ra_un(Ts, Ta) + (phi_salt * pvstar(Ts) - Pa) / Za_un - (Q - Qv(Ta, Pa))
            SolveRoot(state, tol, maxIter, SolFla, Ts, f5, 0.0, Tc)
            Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        return Rs
    varname = EqvarName.DTcdt
    Rs = 0.0
    dTcdt = (1.0 / C) * flux3
    return dTcdt
