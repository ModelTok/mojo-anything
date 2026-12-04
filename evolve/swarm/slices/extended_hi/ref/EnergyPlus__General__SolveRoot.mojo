def SolveRoot[
    F: def(Float64) raises -> Float64
](
    state: EnergyPlusData,
    Eps: Float64,
    MaxIte: Int,
    mut Flag: Int,
    mut XRes: Float64,
    f: F,
    X_0: Float64,
    X_1: Float64,
) raises:
    var SMALL: Float64 = 1.0e-10
    var X0 = X_0
    var X1 = X_1
    var XTemp = X0
    var NIte = 0
    var AltIte = 0

    var Y0 = f(X0)
    var Y1 = f(X1)
    if Y0 * Y1 > 0:
        Flag = -2  # SOLVEROOT_ERROR_INIT
        XRes = X0
        return
    XRes = XTemp

    while True:
        var DY = Y0 - Y1
        if abs(DY) < SMALL:
            DY = SMALL
        if abs(X1 - X0) < SMALL:
            break
        var algo = state.dataRootFinder.rootAlgo
        if algo == RootAlgo.RegulaFalsi:
            XTemp = (Y0 * X1 - Y1 * X0) / DY
        elif algo == RootAlgo.Bisection:
            XTemp = (X1 + X0) / 2.0
        elif algo == RootAlgo.RegulaFalsiThenBisection:
            if NIte > state.dataRootFinder.NumOfIter:
                XTemp = (X1 + X0) / 2.0
            else:
                XTemp = (Y0 * X1 - Y1 * X0) / DY
        elif algo == RootAlgo.BisectionThenRegulaFalsi:
            if NIte <= state.dataRootFinder.NumOfIter:
                XTemp = (X1 + X0) / 2.0
            else:
                XTemp = (Y0 * X1 - Y1 * X0) / DY
        elif algo == RootAlgo.Alternation:
            if AltIte > state.dataRootFinder.NumOfIter:
                XTemp = (X1 + X0) / 2.0
                if AltIte >= 2 * state.dataRootFinder.NumOfIter:
                    AltIte = 0
            else:
                XTemp = (Y0 * X1 - Y1 * X0) / DY
        elif algo == RootAlgo.ShortBisectionThenRegulaFalsi:
            if NIte < 3:
                XTemp = (X1 + X0) / 2.0
            else:
                XTemp = (Y0 * X1 - Y1 * X0) / DY
        else:
            XTemp = (Y0 * X1 - Y1 * X0) / DY

        var YTemp = f(XTemp)

        NIte += 1
        AltIte += 1

        if abs(YTemp) < Eps:
            Flag = NIte
            XRes = XTemp
            return

        if NIte > MaxIte:
            break

        if Y0 < 0.0:
            if YTemp < 0.0:
                X0 = XTemp
                Y0 = YTemp
            else:
                X1 = XTemp
                Y1 = YTemp
        else:
            if YTemp < 0.0:
                X1 = XTemp
                Y1 = YTemp
            else:
                X0 = XTemp
                Y0 = YTemp

    Flag = -1  # SOLVEROOT_ERROR_ITER
    XRes = XTemp
