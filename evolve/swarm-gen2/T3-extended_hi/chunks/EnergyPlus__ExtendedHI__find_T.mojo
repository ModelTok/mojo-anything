from std.math import min

def find_T(mut state: EnergyPlusData, eqvar_name: EqvarName, eqvar: Float64) raises -> Float64:
    var T: Float64
    var SolFla: Int
    comptime Pa0: Float64 = 1.6e3

    if eqvar_name == EqvarName.Phi:
        var T = 0.0
        var SolFla = 0
        SolveRoot(state, tol, maxIter, SolFla, T, lambda (x: Float64) -> Float64: find_eqvar_phi(state, x, 1.0) - eqvar, 0.0, 240.0)
    elif eqvar_name == EqvarName.Rf:
        var T = 0.0
        var SolFla = 0
        SolveRoot(state, tol, maxIter, SolFla, T, lambda (x: Float64) -> Float64: find_eqvar_Rf(state, x, min(1.0, Pa0 / pvstar(x))) - eqvar, 230.0, 300.0)
    elif eqvar_name == EqvarName.Rs:
        var T = 0.0
        var SolFla = 0
        SolveRoot(state, tol, maxIter, SolFla, T, lambda (x: Float64) -> Float64: find_eqvar_rs(state, x, Pa0 / pvstar(x)) - eqvar, 295.0, 350.0)
    else:
        var T = 0.0
        var SolFla = 0
        SolveRoot(state, tol, maxIter, SolFla, T, lambda (x: Float64) -> Float64: find_eqvar_dTcdt(state, x, Pa0 / pvstar(x)) - eqvar, 340.0, 1000.0)

    return T
