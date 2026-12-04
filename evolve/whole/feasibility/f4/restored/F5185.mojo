def ReportCoilSelection__setCoilEntWaterTemp(mut p_state: EnergyPlusData, var p_coilNum: Int32, var p_entWaterTemp: Float64) raises:
        debug_assert(p_coilNum >= 0 and p_coilNum < Int32(len(p_state.dataRptCoilSelection.value()[].coils)))
        var c = p_state.dataRptCoilSelection.value()[].coils[Int(p_coilNum)]
        c.value()[].coilDesWaterEntTemp = p_entWaterTemp
# from F5184
