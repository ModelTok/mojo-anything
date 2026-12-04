def getGroundTemp(mut self, mut p_state: EnergyPlusData) raises -> Float64:
        return self.surfaceGroundTemps[Int(self.timeOfSimInMonths - 1)]
# from F1225
