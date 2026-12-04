def getSpecificHeatTemperatureLimits(mut self, mut p_state: EnergyPlusData, mut p_MinTempLimit: Float64, mut p_MaxTempLimit: Float64) raises:
        p_MinTempLimit = self.CpLowTempValue
        p_MaxTempLimit = self.CpHighTempValue
# from F1027
