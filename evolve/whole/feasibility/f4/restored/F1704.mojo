def getDensity(self, var p_T: Float64) raises -> Float64:
        var lowerPeakTemp: Float64
        if self.peakTempMelting < self.peakTempFreezing:
            lowerPeakTemp = self.peakTempMelting
        else:
            lowerPeakTemp = self.peakTempFreezing
        var upperPeakTemp: Float64
        if self.peakTempMelting > self.peakTempFreezing:
            upperPeakTemp = self.peakTempMelting
        else:
            upperPeakTemp = self.peakTempFreezing
    
        if p_T < lowerPeakTemp:
            return self.fullySolidDensity
        if p_T > upperPeakTemp:
            return self.fullyLiquidDensity
        return (self.fullySolidDensity + self.fullyLiquidDensity) / 2.0
# from F1703
