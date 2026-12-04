def onInitLoopEquip(mut self, mut p_state: EnergyPlusData, p_calledFromLocation: PlantLocation) raises:
        RefrigeratedCase__InitRefrigeration(p_state)
        RefrigeratedCase__InitRefrigerationPlantConnections(p_state)
# from F2222
