def evapCondenserEffectivenessAtSpeedIndex(mut self, mut p_arg0: EnergyPlusData, var p_index: Int32) raises -> Float64:
        return self.normalMode.speeds[Int(p_index)].evap_condenser_effectiveness
# from F438
