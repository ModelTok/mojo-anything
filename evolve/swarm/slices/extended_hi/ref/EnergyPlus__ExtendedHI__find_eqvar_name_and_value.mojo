from std.ffi import external_call

def find_eqvar_name_and_value(
    mut state: EnergyPlusData, Ta: Float64, RH: Float64, mut varname: EqvarName
) raises -> Float64:
    var M: Float64 = 83.6
    var H: Float64 = 1.69
    var A = 0.202 * external_call["pow", Float64](M, Float64(0.425)) * external_call["pow", Float64](H, Float64(0.725))
    var cpc: Float64 = 3492.0
    var C = M * cpc / A
    var Q: Float64 = 180.0
    var phi_salt: Float64 = 0.9
    var Tc: Float64 = 310.0
    var Pc = phi_salt * pvstar(Tc)
    var r: Float64 = 124.0
    var Za = Float64(60.6) / Float64(17.4)
    var Za_bar = Float64(60.6) / Float64(11.6)
    var Za_un = Float64(60.6) / Float64(12.3)

    var Pa = RH * pvstar(Ta)
    var Rs: Float64 = 0.0387
    var phi: Float64 = 0.84
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + Za)
    var m_bar = (Pc - Pa) / (ZsRs + Za_bar)

    var SolFla = 0
    var Ts: Float64 = 0.0
    var Rs0 = Rs
    var ZsRs0 = ZsRs

    def f_ts(t: Float64) raises {imm} -> Float64:
        return (t - Ta) / Ra(t, Ta) + (Pc - Pa) / (ZsRs0 + Za) - (Tc - t) / Rs0

    SolveRoot(state, tol, maxIter, SolFla, Ts, f_ts, max(0.0, min(Tc, Ta) - Rs * abs(m)), max(Tc, Ta) + Rs * abs(m))

    var Tf: Float64 = 0.0

    def f_tf(t: Float64) raises {imm} -> Float64:
        return (t - Ta) / Ra_bar(t, Ta) + (Pc - Pa) / (ZsRs0 + Za_bar) - (Tc - t) / Rs0

    SolveRoot(
        state, tol, maxIter, SolFla, Tf, f_tf, max(0.0, min(Tc, Ta) - Rs * abs(m_bar)), max(Tc, Ta) + Rs * abs(m_bar)
    )
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    var flux2 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs - phi * (Tc - Tf) / Rs
    var Rf: Float64

    if flux1 <= 0.0:
        varname = EqvarName.Phi
        phi = 1.0 - (Q - Qv(Ta, Pa)) * Rs / (Tc - Ts)
        return phi
    if flux2 <= 0.0:
        varname = EqvarName.Rf
        var Ts_bar = Tc - (Q - Qv(Ta, Pa)) * Rs / phi + (1.0 / phi - 1.0) * (Tc - Ts)

        def f_rf(t: Float64) raises {imm} -> Float64:
            return (t - Ta) / Ra_bar(t, Ta) + (Pc - Pa) * (t - Ta) / (
                (ZsRs0 + Za_bar) * (t - Ta) + r * Ra_bar(t, Ta) * (Ts_bar - t)
            ) - (Tc - Ts_bar) / Rs0

        SolveRoot(state, tol, maxIter, SolFla, Tf, f_rf, Ta, Ts_bar)
        Rf = Ra_bar(Tf, Ta) * (Ts_bar - Tf) / (Tf - Ta)
        return Rf
    var flux3 = Q - Qv(Ta, Pa) - (Tc - Ta) / Ra_un(Tc, Ta) - (phi_salt * pvstar(Tc) - Pa) / Za_un
    if flux3 < 0.0:
        varname = EqvarName.Rs

        def f_un(t: Float64) raises {imm} -> Float64:
            return (t - Ta) / Ra_un(t, Ta) + (Pc - Pa) / (Zs((Tc - t) / (Q - Qv(Ta, Pa))) + Za_un) - (Q - Qv(Ta, Pa))

        SolveRoot(state, tol, maxIter, SolFla, Ts, f_un, 0.0, Tc)
        Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        ZsRs = Zs(Rs)
        var Ps = Pc - (Pc - Pa) * ZsRs / (ZsRs + Za_un)
        if Ps > phi_salt * pvstar(Ts):

            def f_ps(t: Float64) raises {imm} -> Float64:
                return (t - Ta) / Ra_un(t, Ta) + (phi_salt * pvstar(t) - Pa) / Za_un - (Q - Qv(Ta, Pa))

            SolveRoot(state, tol, maxIter, SolFla, Ts, f_ps, 0.0, Tc)
            Rs = (Tc - Ts) / (Q - Qv(Ta, Pa))
        return Rs
    varname = EqvarName.DTcdt
    # The C++ also sets Rs = 0.0 here, which nothing reads; mojo build --Werror refuses the store.
    return (1.0 / C) * flux3
