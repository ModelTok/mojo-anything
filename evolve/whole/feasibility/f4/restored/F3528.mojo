def DataSurfaces__ANY_BLIND(var p_ShadingFlag: DataSurfaces__WinShadingType) raises -> Bool:
        return (p_ShadingFlag == DataSurfaces__WinShadingType.IntBlind or p_ShadingFlag == DataSurfaces__WinShadingType.ExtBlind or p_ShadingFlag == DataSurfaces__WinShadingType.BGBlind)
# from F3526
