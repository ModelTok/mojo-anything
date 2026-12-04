def getGroundTemp(mut self, mut p_state: EnergyPlusData) raises -> Float64:
        return self.deepGroundTemps[Int(self.timeOfSimInMonths - 1)]
# from F1225
