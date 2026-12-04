from std.math import abs, min, max

def find_T(mut state: EnergyPlusData, eqvar_name: EqvarName, eqvar: Float64) raises -> Float64:
    var T: Float64
    var SolFla: Int
    comptime Pa0: Float64 = 1.6e3
    if eqvar_name == EqvarName.Phi:
        def f(state: EnergyPlusData, T: Float64) raises -> Float64:
            return find_eqvar_phi(state, T, 1.0) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f, 0.0, 240.0)
    elif eqvar_name == EqvarName.Rf:
        def f(state: EnergyPlusData, T: Float64) raises -> Float64:
            return find_eqvar_Rf(state, T, min(1.0, Pa0 / pvstar(T))) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f, 230.0, 300.0)
    elif eqvar_name == EqvarName.Rs:
        def f(state: EnergyPlusData, T: Float64) raises -> Float64:
            return find_eqvar_rs(state, T, Pa0 / pvstar(T)) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f, 295.0, 350.0)
    else:
        def f(state: EnergyPlusData, T: Float64) raises -> Float64:
            return find_eqvar_dTcdt(state, T, Pa0 / pvstar(T)) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f, 340.0, 1000.0)
    return T
