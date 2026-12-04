def applyTermUnitSizingHeatFlow(mut self, var p_heatFlowWithOA: Float64, var p_heatFlowNoOA: Float64) raises -> Float64:
        var heatFlowRatio = 1.0
        if self.SpecDesHeatSATRatio > 0.0:
            heatFlowRatio = self.SpecDesSensHeatingFrac / self.SpecDesHeatSATRatio
        else:
            heatFlowRatio = self.SpecDesSensHeatingFrac
        var adjustedFlow = p_heatFlowNoOA * heatFlowRatio + (p_heatFlowWithOA - p_heatFlowNoOA) * self.SpecMinOAFrac
        return adjustedFlow
# from F689
