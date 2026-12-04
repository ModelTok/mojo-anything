def ReportCoilSelection__setCoilReheatMultiplier(mut p_state: EnergyPlusData, var p_coilNum: Int32, var p_multiplierReheatLoad: Float64) raises:
        debug_assert(p_coilNum >= 0 and p_coilNum < Int32(len(p_state.dataRptCoilSelection.value()[].coils)))
        var c = p_state.dataRptCoilSelection.value()[].coils[Int(p_coilNum)]
        c.value()[].reheatLoadMult = p_multiplierReheatLoad
# from F5184
