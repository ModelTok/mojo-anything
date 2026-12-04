def ShowRecurringWarningErrorAtEnd(mut p_state: EnergyPlusData, p_Message: String, mut p_MsgIndex: Int32, var p_val: Float64, p_units: String) raises:
        var lookup = " ** Warning ** " + p_Message
        p_state.dataErrTracking.value()[].TotalWarningErrors += 1
        StoreRecurringErrorMessage(p_state, lookup, p_MsgIndex, ObjexxFCL__Optional[Float64](p_val), ObjexxFCL__Optional[Float64](p_val), ObjexxFCL__Optional[Float64](), p_units, p_units, "")
# from F5900
