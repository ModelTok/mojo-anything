def OutdoorAirUnit__GetOutdoorAirUnitZoneInletNode(mut p_state: EnergyPlusData, var p_OAUnitNum: Int32) raises -> Int32:
        var GetOutdoorAirUnitZoneInletNode: Int32 = 0
        if p_state.dataOutdoorAirUnit.value()[].GetOutdoorAirUnitInputFlag:
            OutdoorAirUnit__GetOutdoorAirUnitInputs(p_state)
            p_state.dataOutdoorAirUnit.value()[].GetOutdoorAirUnitInputFlag = False
        if p_OAUnitNum > 0 and p_OAUnitNum <= p_state.dataOutdoorAirUnit.value()[].NumOfOAUnits:
            GetOutdoorAirUnitZoneInletNode = p_state.dataOutdoorAirUnit.value()[].OutAirUnit[Int(p_OAUnitNum)].AirOutletNode
        return GetOutdoorAirUnitZoneInletNode
# from F4613
