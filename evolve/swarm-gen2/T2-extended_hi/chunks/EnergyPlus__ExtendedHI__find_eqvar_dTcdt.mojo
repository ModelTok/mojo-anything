from std.math import pow, abs

def find_eqvar_dTcdt(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    var M = 83.6
    var H = 1.69
    var A = 0.202 * pow(M, 0.425) * pow(H, 0.725)
    var cpc = 3492.0
    var C = M * cpc / A
    var Q = 180.0
    var phi_salt = 0.9
    var Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var Za = 60.6 / 17.4
    var Za_bar = 60.6 / 11.6
    var Za_un = 60.6 / 12.3
    var dTcdt = 0.0
    var Pa = RH * pvstar(Ta)
    var Rs = 0.0387
    var ZsRs = Zs(Rs)
    var phi = 0.84
    var m = (Pc - Pa) / (ZsRs + Za)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)
    var Ts: Float64
    var SolFla: Int
    var lo1 = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var hi1 = max(Tc, Ta) + Rs * abs(m)
    def f1(Ts: Float64) raises -> Float64:
        return (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - Ts) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, f1, lo1, hi1)
    var Tf: Float64
    var lo2 = max(0.0, min(Tc, Ta) - Rs * abs(m_bar))
    var hi2 = max(Tc, Ta) + Rs * abs(m_bar)
    def f2(Tf: Float64) raises -> Float64:
        return (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) / (ZsRs + Za_bar) - (Tc - Tf) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Tf, f2, lo2, hi2)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux1 > 0.0 and flux2 > 0.0 and flux3 >= 0.0:
        dTcdt = (1.0 / C) * flux3
    return dTcdt
