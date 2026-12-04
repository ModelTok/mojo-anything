def DataSurfaces__ANY_INTERIOR_SHADE_BLIND(var p_ShadingFlag: DataSurfaces__WinShadingType) raises -> Bool:
        return p_ShadingFlag == DataSurfaces__WinShadingType.IntShade or p_ShadingFlag == DataSurfaces__WinShadingType.IntBlind
# from F3523
