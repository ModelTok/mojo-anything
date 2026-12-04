from std.utils.numerics import inf


def find_eqvar_Rf(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    var Q: Float64 = 180.0
    var phi_salt: Float64 = 0.9
    var Tc: Float64 = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var r: Float64 = 124.0
    var Za = Float64(60.6) / Float64(17.4)
    var Za_bar = Float64(60.6) / Float64(11.6)

    var Pa = RH * pvstar(Ta)
    var Rs: Float64 = 0.0387
    var phi: Float64 = 0.84
    var ZsRs = Zs(Rs)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)
    var m = (Pc - Pa) / (ZsRs + Za)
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
    var Rf: Float64
    if flux1 <= 0.0:
        Rf = inf[DType.float64]()
    elif flux2 <= 0.0:
        var Ts_bar = Tc - (Q - Qv(Ta, Pa)) * Rs / phi + (1.0 / phi - 1.0) * (Tc - Ts)

        def f_rf(t: Float64) raises {imm} -> Float64:
            return (t - Ta) / Ra_bar(t, Ta) + (Pc - Pa) * (t - Ta) / (
                (ZsRs + Za_bar) * (t - Ta) + r * Ra_bar(t, Ta) * (Ts_bar - t)
            ) - (Tc - Ts_bar) / Rs

        SolveRoot(state, tol, maxIter, SolFla, Tf, f_rf, Ta, Ts_bar)
        Rf = Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
    else:
        Rf = 0.0
    return Rf
