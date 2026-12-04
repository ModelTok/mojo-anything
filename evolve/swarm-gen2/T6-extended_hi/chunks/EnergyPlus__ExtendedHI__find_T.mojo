def find_T(mut state: EnergyPlusData, eqvar_name: EqvarName, eqvar: Float64) raises -> Float64:
    var T: Float64 = 0.0
    var SolFla: Int = 0
    comptime Pa0: Float64 = 1.6e3
    if eqvar_name == EqvarName.Phi:
        fn f1(x: Float64) raises -> Float64:
            return find_eqvar_phi(state, x, 1.0) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f1, 0.0, 240.0)
    elif eqvar_name == EqvarName.Rf:
        fn f2(x: Float64) raises -> Float64:
            return find_eqvar_Rf(state, x, min(1.0, Pa0 / pvstar(x))) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f2, 230.0, 300.0)
    elif eqvar_name == EqvarName.Rs:
        fn f3(x: Float64) raises -> Float64:
            return find_eqvar_rs(state, x, Pa0 / pvstar(x)) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f3, 295.0, 350.0)
    else:
        fn f4(x: Float64) raises -> Float64:
            return find_eqvar_dTcdt(state, x, Pa0 / pvstar(x)) - eqvar
        SolveRoot(state, tol, maxIter, SolFla, T, f4, 340.0, 1000.0)
    return T
