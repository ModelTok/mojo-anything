def getAirOutNode(mut self, mut p_state: EnergyPlusData, var p_UnitarySysName: String, var p_ZoneOAUnitNum: Int32, mut p_errFlag: Bool) raises -> Int32:
        if p_state.dataUnitarySystems.value()[].getInputOnceFlag:
            UnitarySystems__UnitarySys.getUnitarySystemInput(p_state, p_UnitarySysName, False, p_ZoneOAUnitNum)
            p_state.dataUnitarySystems.value()[].getInputOnceFlag = False
        var airNode: Int32 = 0
        for UnitarySysNum in range(p_state.dataUnitarySystems.value()[].numUnitarySystems):
            if Util__SameString(p_UnitarySysName, p_state.dataUnitarySystems.value()[].unitarySys[Int(UnitarySysNum)].Name):
                airNode = self.AirOutNode
                break
        if airNode == 0:
            p_errFlag = True
        return airNode
# from F2845
