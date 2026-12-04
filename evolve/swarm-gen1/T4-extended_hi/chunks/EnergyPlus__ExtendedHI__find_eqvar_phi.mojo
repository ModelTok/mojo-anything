def find_eqvar_phi(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    comptime Q = 180.0
    comptime phi_salt = 0.9
    comptime Tc = 310.0
    var Pc = phi_salt * pvstar(Tc)
    comptime Za = 60.6 / 17.4
    var phi = 0.84
    var Pa = RH * pvstar(Ta)
    comptime Rs = 0.0387
    var ZsRs = Zs(Rs)
    var m = (Pc - Pa) / (ZsRs + Za)
    var Ts: Float64
    var SolFla: Int
    var lo = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var hi = max(Tc, Ta) + Rs * abs(m)
    var Ta_c = Ta
    var Pc_c = Pc
    var Pa_c = Pa
    var ZsRs_c = ZsRs
    var fTs = def(Ts: Float64) raises -> Float64:
        return (Ts - Ta_c) / Ra(Ts, Ta_c) + (Pc_c - Pa_c) / (ZsRs_c + Za) - (Tc - Ts) / Rs
    SolveRoot(state, tol, maxIter, SolFla, Ts, fTs, lo, hi)
    var flux1 = Q - Qv(Ta, Pa) - (1.0 - phi) * (Tc - Ts) / Rs
    if flux1 <= 0.0:
        phi = 1.0 - (Q - Qv(Ta, Pa)) * Rs / (Tc - Ts)
    return phi
