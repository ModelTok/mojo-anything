def Convect__CalcKhalifaEq6NonHeatedWalls(var p_DeltaTemp: Float64) raises -> Float64:
        return 2.30 * libm_pow(libm_fabs(p_DeltaTemp), 0.24)
# from F3296
