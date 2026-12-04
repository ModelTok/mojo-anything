def getMaxVal(mut self, mut p_state: EnergyPlusData) raises -> Float64:
        if not self.isMinMaxSet:
            self.setMinMaxVals(p_state)
        return self.maxVal
# from F2498
