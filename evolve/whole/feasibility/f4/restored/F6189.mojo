def WindowAC__GetWindowACOutAirNode(mut p_state: EnergyPlusData, var p_WindACNum: Int32) raises -> Int32:
        if p_state.dataWindowAC.value()[].GetWindowACInputFlag:
            WindowAC__GetWindowAC(p_state)
            p_state.dataWindowAC.value()[].GetWindowACInputFlag = False
        ref windAC = p_state.dataWindowAC.value()[].WindAC[Int(p_WindACNum)]
        return windAC.OutsideAirNode
# from F6188
