def Convect__CalcKhalifaEq5WallsNearHeat(var p_DeltaTemp: Float64) raises -> Float64:
        return 1.98 * libm_pow(libm_fabs(p_DeltaTemp), 0.32)
# from F3296
