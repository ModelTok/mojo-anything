def FanCoilUnits__GetFanCoilZoneInletAirNode(mut p_state: EnergyPlusData, var p_FanCoilNum: Int32) raises -> Int32:
        if p_state.dataFanCoilUnits.value()[].GetFanCoilInputFlag:
            FanCoilUnits__GetFanCoilUnits(p_state)
            p_state.dataFanCoilUnits.value()[].GetFanCoilInputFlag = False
    
        if p_FanCoilNum > 0 and p_FanCoilNum <= p_state.dataFanCoilUnits.value()[].NumFanCoils:
            return p_state.dataFanCoilUnits.value()[].FanCoil[Int(p_FanCoilNum)].AirOutNode
    
        return 0
# from F3865
