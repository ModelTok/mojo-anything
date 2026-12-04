def ReportCoilSelection__setCoilWaterDeltaT(mut p_state: EnergyPlusData, var p_coilNum: Int32, var p_CoilWaterDeltaT: Float64) raises:
        debug_assert(p_coilNum >= 0 and p_coilNum < Int32(len(p_state.dataRptCoilSelection.value()[].coils)))
        var c = p_state.dataRptCoilSelection.value()[].coils[Int(p_coilNum)]
        c.value()[].coilDesWaterTempDiff = p_CoilWaterDeltaT
# from F5184
