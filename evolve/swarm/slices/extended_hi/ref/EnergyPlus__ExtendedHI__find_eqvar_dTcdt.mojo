from std.ffi import external_call

def find_eqvar_dTcdt(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    # SAFETY: pow and exp of the C library, as the C++ calls; they take and return doubles only.
    var M: Float64 = 83.6
    var H: Float64 = 1.69
    var A = 0.202 * external_call["pow", Float64](M, Float64(0.425)) * external_call["pow", Float64](H, Float64(0.725))
    var cpc: Float64 = 3492.0
    var C = M * cpc / A
    var Q: Float64 = 180.0
    var phi_salt: Float64 = 0.9
    var Tc: Float64 = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var Za = Float64(60.6) / Float64(17.4)
    var Za_bar = Float64(60.6) / Float64(11.6)
    var Za_un = Float64(60.6) / Float64(12.3)

    var dTcdt: Float64 = 0.0
    var Pa = RH * pvstar(Ta)
    var Rs: Float64 = 0.0387
    var ZsRs = Zs(Rs)
    var phi: Float64 = 0.84
    var m = (Pc - Pa) / (ZsRs + Za)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)
    var Ts: Float64 = 0.0
    var SolFla = 0

    def f_ts(t: Float64) raises {imm} -> Float64:
        return (t - Ta) / Ra(t, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - t) / Rs

    SolveRoot(state, tol, maxIter, SolFla, Ts, f_ts, max(0.0, min(Tc, Ta) - Rs * abs(m)), max(Tc, Ta) + Rs * abs(m))
    var Tf: Float64 = 0.0

    def f_tf(t: Float64) raises {imm} -> Float64:
        return (t - Ta) / Ra_bar(t, Ta) + (Pc - Pa) / (ZsRs + Za_bar) - (Tc - t) / Rs

    SolveRoot(
        state, tol, maxIter, SolFla, Tf, f_tf, max(0.0, min(Tc, Ta) - Rs * abs(m_bar)), max(Tc, Ta) + Rs * abs(m_bar)
    )
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux1 > 0.0 and flux2 > 0.0 and flux3 >= 0.0:
        dTcdt = (1.0 / C) * flux3
    return dTcdt
