def getLossRateForInputPower(mut self, mut p_state: EnergyPlusData, var p_powerIntoTransformer: Float64) raises -> Float64:
        self.manageTransformers(p_state, p_powerIntoTransformer)
        return self.totalLossRate_
# from F930
