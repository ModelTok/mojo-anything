from std.math import min

def find_T(mut state: EnergyPlusData, eqvar_name: EqvarName, eqvar: Float64) raises -> Float64:
    var T: Float64
    var SolFla: Int
    comptime Pa0: Float64 = 1.6e3

    if eqvar_name == EqvarName.Phi:
        @__parameter
        def phi_f(T: Float64) raises -> Float64:
            return find_eqvar_phi(state, T, 1.0) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, phi_f, 0.0, 240.0)
    elif eqvar_name == EqvarName.Rf:
        @__parameter
        def rf_f(T: Float64) raises -> Float64:
            return find_eqvar_Rf(state, T, min(1.0, Pa0 / pvstar(T))) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, rf_f, 230.0, 300.0)
    elif eqvar_name == EqvarName.Rs:
        @__parameter
        def rs_f(T: Float64) raises -> Float64:
            return find_eqvar_rs(state, T, Pa0 / pvstar(T)) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, rs_f, 295.0, 350.0)
    else:
        @__parameter
        def dtcdt_f(T: Float64) raises -> Float64:
            return find_eqvar_dTcdt(state, T, Pa0 / pvstar(T)) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, dtcdt_f, 340.0, 1000.0)

    return T
