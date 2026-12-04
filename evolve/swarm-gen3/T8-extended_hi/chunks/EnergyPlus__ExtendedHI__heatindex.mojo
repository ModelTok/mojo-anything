from std.math import pow
from module import RootAlgo, EnergyPlusData, EqvarName, tol, maxIter, pvstar, Qv, Zs, Ra, Ra_bar, Ra_un, find_eqvar_name_and_value, find_T, SolveRoot

def heatindex(mut state: EnergyPlusData, Ta: Float64, RH: Float64) raises -> Float64:
    var rootAlgoBackup = state.dataRootFinder.rootAlgo
    state.dataRootFinder.rootAlgo = RootAlgo.ShortBisectionThenRegulaFalsi
    var eqvar_name = EqvarName.Invalid
    var eqvar_value = find_eqvar_name_and_value(state, Ta, RH, eqvar_name)
    var T = find_T(state, eqvar_name, eqvar_value)
    if Ta == 0.0:
        T = 0.0
    state.dataRootFinder.rootAlgo = rootAlgoBackup
    return T
