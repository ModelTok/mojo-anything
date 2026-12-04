def Convect__CalcKhalifaEq4CeilingAwayFromHeat(var p_DeltaTemp: Float64) raises -> Float64:
        return 2.72 * libm_pow(libm_fabs(p_DeltaTemp), 0.13)
# from F3296
