from std.math import exp, pow, abs, max, min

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
    var Ts: Float64 = 0.0
    var SolFla: Int = 0
    var X0 = max(0.0, min(Tc, Ta) - Rs * abs(m))
    var X1 = max(Tc, Ta) + Rs * abs(m)
    var XTemp = X0
    var NIte = 0
    var AltIte = 0
    var Y0 = (X0 - Ta) / Ra(X0, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - X0) / Rs
    var Y1 = (X1 - Ta) / Ra(X1, Ta) + (Pc - Pa) / (ZsRs + Za) - (Tc - X1) / Rs
    if Y0 * Y1 > 0.0:
        SolFla = -2
        Ts = X0
    else:
        Ts = XTemp
        while True:
            var DY = Y0 - Y1
            if abs(DY) < 1.0e-10:
                DY = 1.0e-10
            if abs(X1 - X0) < 1.0e-10:
                break
            if state.dataRootFinder.rootAlgo == RootAlgo.RegulaFalsi:
                XTemp = (Y0 * X1 - Y1 * X0) / DY
            elif state.dataRootFinder.rootAlgo == RootAlgo.Bisection:
                XTemp = (X1 + X0) / 2.0
            elif state.dataRootFinder.rootAlgo == RootAlgo.RegulaFalsiThenBisection:
                if NIte > state.dataRootFinder.NumOfIter:
                    XTemp = (X1 + X0) / 2.0
                else:
                    XTemp = (Y0 * X1 - Y1 * X0) / DY
            elif state.dataRootFinder.rootAlgo == RootAlgo.BisectionThenRegulaFalsi:
                if NIte <= state.dataRootFinder.NumOfIter:
                    XTemp = (X1 + X0) / 2.0
                else:
                    XTemp = (Y0 * X1 - Y1 * X0) / DY
            elif state.dataRootFinder.rootAlgo == RootAlgo.Alternation:
                if AltIte > state.dataRootFinder.NumOfIter:
                    XTemp = (X1 + X0) / 2.0
                    if AltIte >= 2 * state.dataRootFinder.NumOfIter:
                        AltIte = 0
                else:
                    XTemp = (Y0 * X1 - Y1 * X0) / DY
            elif state.dataRootFinder.rootAlgo == RootAlgo.ShortBisectionThenRegulaFalsi:
                if NIte < 3:
                    XTemp = (X1 + X0) / 2.0
                else:
                    XTemp = (Y0 * X1 - Y1 * X0) / DY
            else:
                XTemp = (Y0 * X1 - Y1 * X0) / DY
            var YTemp = (XTemp - Ta) / Ra(XTemp, Ta) + (Pc - Pa) /
