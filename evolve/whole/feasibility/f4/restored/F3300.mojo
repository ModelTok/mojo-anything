def Convect__CalcKhalifaEq7Ceiling(var p_DeltaTemp: Float64) raises -> Float64:
        return 3.10 * libm_pow(libm_fabs(p_DeltaTemp), 0.17)
# from F3296
