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
    var Ts = 0.0
    var SolFla = 0
    var lo1 = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var hi1 = max(Tc, Ta) + Rs * abs(m)
    def f1(x: Float64) raises -> Float64:
        return (x - Ta) / Ra(x, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - x) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, f1, lo1, hi1)
    var Tf = 0.0
    var lo2 = max(0.0, min(Tc, Ta) - Rs * abs(m_bar))
    var hi2 = max(Tc, Ta) + Rs * abs(m_bar)
    def f2(x: Float64) raises -> Float64:
        return (x - Ta) / Ra_bar(x, Ta) + (Pc - Pa) / (ZsRs + Za_bar) - (Tc - x) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Tf, f2, lo2, hi2)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux1 > 0.0 and flux2 > 0.0:
        if flux3 < 0.0:
            def f3(x: Float64) raises -> Float64:
                return (x - Ta) / Ra_un(x, Ta) + (Pc - Pa) / (Zs((Tc - x) / (Q - Qv(Ta, Pa))) + Za_un) - (Q - Qv(Ta, Pa))
            SolveRoot(state, tol, maxIter, SolFla, Ts, f3, 0.0, Tc)
            Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
            ZsRs = Zs(Rs)
            var Ps = Pc - (Pc - Pa) * ZsRs / (ZsRs + Za_un)
            if Ps > phi_salt * pvstar(Ts):
                def f4(x: Float64) raises -> Float64:
                    return (x - Ta) / Ra_un(x, Ta) + (phi_salt * pvstar(x) - Pa) / Za_un - (Q - Qv(Ta, Pa))
                SolveRoot(state, tol, maxIter, SolFla, Ts, f4, 0.0, Tc)
                Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        else:
            Rs = 0.0
    return Rs
