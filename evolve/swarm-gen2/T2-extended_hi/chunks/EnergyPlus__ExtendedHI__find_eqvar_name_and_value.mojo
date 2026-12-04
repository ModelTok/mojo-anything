from std.math import pow, abs

def find_eqvar_name_and_value(mut state: EnergyPlusData, Ta: Float64, RH: Float64, mut varname: EqvarName) raises -> Float64:
    var A = 0.202 * pow(83.6, 0.425) * pow(1.69, 0.725)
    var C = 83.6 * 3492.0 / A
    var Pc = 0.9 * pvstar(310.0)
    var Pa = RH * pvstar(Ta)
    var Rs = 0.0387
    var phi = 0.84
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + 60.6 / 17.4)
    var m_bar = (Pc - Pa) / (ZsRs + 60.6 / 11.6)
    var SolFla = 0
    var Ts = 0.0
    var f1 = def(Ts: Float64) raises -> Float64:
        return (Ts - Ta) / Ra(Ts, Ta) + (Pc - Pa) / (ZsRs + 60.6 / 17.4) - (310.0 - Ts) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, f1, max(0.0, min(310.0, Ta) - Rs * abs(m)), max(310.0, Ta) + Rs * abs(m))
    var Tf = 0.0
    var f2 = def(Tf: Float64) raises -> Float64:
        return (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) / (ZsRs + 60.6 / 11.6) - (310.0 - Tf) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Tf, f2, max(0.0, min(310.0, Ta) - Rs * abs(m_bar)), max(310.0, Ta) + Rs * abs(m_bar))
    var flux1 = 180.0 - Qv(Ta, Pa) - (1.0 - phi) * (310.0 - Ts) / Rs
    var flux2 = 180.0 - Qv(Ta, Pa) - (1.0 - phi) * (310.0 - Ts) / Rs - phi * (310.0 - Tf) / Rs
    if flux1 <= 0.0:
        varname = EqvarName.Phi
        phi = 1.0 - (180.0 - Qv(Ta, Pa)) * Rs / (310.0 - Ts)
        return phi
    if flux2 <= 0.0:
        varname = EqvarName.Rf
        var Ts_bar = 310.0 - (180.0 - Qv(Ta, Pa)) * Rs / phi + (1.0 / phi - 1.0) * (310.0 - Ts)
        var f3 = def(Tf: Float64) raises -> Float64:
            return (Tf - Ta) / Ra_bar(Tf, Ta) + (Pc - Pa) * (Tf - Ta) / ((ZsRs + 60.6 / 11.6) * (Tf - Ta) + 124.0 * Ra_bar(Tf, Ta) * (Ts_bar - Tf)) - (310.0 - Ts_bar) / Rs
        SolveRoot(state, tol, maxIter, SolFla, Tf, f3, Ta, Ts_bar)
        return Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
    var flux3 = 180.0 - Qv(Ta, Pa) - (310.0 - Ta) / Ra_un(310.0, Ta) - (0.9 * pvstar(310.0) - Pa) / (60.6 / 12.3)
    if flux3 < 0.0:
        varname = EqvarName.Rs
        var f4 = def(Ts: Float64) raises -> Float64:
            return (Ts - Ta) / Ra_un(Ts, Ta) + (Pc - Pa) / (Zs((310.0 - Ts) / (180.0 - Qv(Ta, Pa))) + 60.6 / 12.3) - (180.0 - Qv(Ta, Pa))
        SolveRoot(state, tol, maxIter, SolFla, Ts, f4, 0.0, 310.0)
        Rs = (310.0 - Ts) / (180.0 - Qv(Ta, Pa))
        ZsRs = Zs(Rs)
        var Ps = Pc - (Pc - Pa) * ZsRs / (ZsRs + 60.6 / 12.3)
        if Ps > 0.9 * pvstar(Ts):
            var f5 = def(Ts: Float64) raises -> Float64:
                return (Ts - Ta) / Ra_un(Ts, Ta) + (0.9 * pvstar(Ts) - Pa) / (60.6 / 12.3) - (180.0 - Qv(Ta, Pa))
            SolveRoot(state, tol, maxIter, SolFla, Ts, f5, 0.0, 310.0)
            Rs = (310.0 - Ts) / (180.0 - Qv(Ta, Pa))
        return Rs
    varname = EqvarName.DTcdt
    return (1.0 / C) * flux3
