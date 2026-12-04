def getDesignCapacities(mut self, mut p_state: EnergyPlusData, p_calledFromLocation: PlantLocation, mut p_MaxLoad: Float64, mut p_MinLoad: Float64, mut p_OptLoad: Float64) raises:
        p_MaxLoad = 0.0
        p_MinLoad = 0.0
        p_OptLoad = 0.0
# from F1100
