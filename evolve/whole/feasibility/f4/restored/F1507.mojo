def MeetsSupplyAirRHOC(mut self, mut p_state: EnergyPlusData, var p_SupplyW: Float64) raises -> Bool:
        var MinRH: Float64 = 10.0
        var MaxRH: Float64 = 20.0
        if self.RHsaMinSched is not None:
            var sched = self.RHsaMinSched.value()
            MinRH = sched[].getCurrentVal()
        if self.RHsaMaxSched is not None:
            var sched2 = self.RHsaMaxSched.value()
            MaxRH = sched2[].getCurrentVal()
        if p_SupplyW < MinRH or p_SupplyW > MaxRH:
            return False
        return True
# from F1506
