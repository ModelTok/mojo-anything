def find_T(mut state: EnergyPlusData, eqvar_name: EqvarName, eqvar: Float64) raises -> Float64:
    var T: Float64
    var SolFla: Int
    comptime Pa0: Float64 = 1.6e3
    var state_c = state
    var eqvar_c = eqvar
    var phi_f = def(T: Float64) raises -> Float64:
        return find_eqvar_phi(state_c, T, 1.0) - eqvar_c
    var rf_f = def(T: Float64) raises -> Float64:
        return find_eqvar_Rf(state_c, T, min(1.0, Pa0 / pvstar(T))) - eqvar_c
    var rs_f = def(T: Float64) raises -> Float64:
        return find_eqvar_rs(state_c, T, Pa0 / pvstar(T)) - eqvar_c
    var dTcdt_f = def(T: Float64) raises -> Float64:
        return find_eqvar_dTcdt(state_c, T, Pa0 / pvstar(T)) - eqvar_c
    if eqvar_name == EqvarName.Phi:
        SolveRoot(state, tol, maxIter, SolFla, T, phi_f, 0.0, 240.0)
    elif eqvar_name == EqvarName.Rf:
        SolveRoot(state, tol, maxIter, SolFla, T, rf_f, 230.0, 300.0)
    elif eqvar_name == EqvarName.Rs:
        SolveRoot(state, tol, maxIter, SolFla, T, rs_f, 295.0, 350.0)
    else:
        SolveRoot(state, tol, maxIter, SolFla, T, dTcdt_f, 340.0, 1000.0)
    return T
