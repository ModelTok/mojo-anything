def find_T(mut state: EnergyPlusData, eqvar_name: EqvarName, eqvar: Float64) raises -> Float64:
    var T: Float64 = 0.0
    var SolFla = 0
    var Pa0: Float64 = 1.6e3
    # SolveRoot reads the state while the function it evaluates may change it, as the C++ passes
    # one state to both; Mojo does not allow both borrows at once, so SolveRoot reads a copy.
    var settings = state.copy()

    if eqvar_name == EqvarName.Phi:

        def f_phi(t: Float64) raises {mut state, imm eqvar} -> Float64:
            return find_eqvar_phi(state, t, 1.0) - eqvar

        SolveRoot(settings, tol, maxIter, SolFla, T, f_phi, 0.0, 240.0)
    elif eqvar_name == EqvarName.Rf:

        def f_rf(t: Float64) raises {mut state, imm eqvar, imm Pa0} -> Float64:
            return find_eqvar_Rf(state, t, min(1.0, Pa0 / pvstar(t))) - eqvar

        SolveRoot(settings, tol, maxIter, SolFla, T, f_rf, 230.0, 300.0)
    elif eqvar_name == EqvarName.Rs:

        def f_rs(t: Float64) raises {mut state, imm eqvar, imm Pa0} -> Float64:
            return find_eqvar_rs(state, t, Pa0 / pvstar(t)) - eqvar

        SolveRoot(settings, tol, maxIter, SolFla, T, f_rs, 295.0, 350.0)
    else:

        def f_dt(t: Float64) raises {mut state, imm eqvar, imm Pa0} -> Float64:
            return find_eqvar_dTcdt(state, t, Pa0 / pvstar(t)) - eqvar

        SolveRoot(settings, tol, maxIter, SolFla, T, f_dt, 340.0, 1000.0)

    return T
