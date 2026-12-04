def DataSurfaces__ANY_BETWEENGLASS_SHADE_BLIND(var p_ShadingFlag: DataSurfaces__WinShadingType) raises -> Bool:
        return p_ShadingFlag == DataSurfaces__WinShadingType.BGShade or p_ShadingFlag == DataSurfaces__WinShadingType.BGBlind
# from F3523
