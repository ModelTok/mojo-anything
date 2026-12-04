def GetBasementFloorHeatFlux(mut self, mut p_state: EnergyPlusData) raises -> Float64:
        var RunningSummation: Float64 = 0.0
        var numSurfaces: UInt32 = UInt32(len(self.BasementZone.FloorSurfacePointers))
        for surfaceIndex in self.BasementZone.FloorSurfacePointers:
            RunningSummation += p_state.dataHeatBalSurf.value()[].SurfQdotConvOutPerArea[Int(surfaceIndex)]
        return -RunningSummation / Float64(numSurfaces)
# from F2109
