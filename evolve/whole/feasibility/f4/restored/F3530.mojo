def DataSurfaces__ANY_EXTERIOR_SHADE_BLIND_SCREEN(var p_ShadingFlag: DataSurfaces__WinShadingType) raises -> Bool:
        return (p_ShadingFlag == DataSurfaces__WinShadingType.ExtShade or p_ShadingFlag == DataSurfaces__WinShadingType.ExtBlind or p_ShadingFlag == DataSurfaces__WinShadingType.ExtScreen)
# from F3526
