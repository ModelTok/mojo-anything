def Convect__CalcKaradagChilledCeiling(var p_DeltaTemp: Float64) raises -> Float64:
        return 3.1 * libm_pow(libm_fabs(p_DeltaTemp), 0.22)
# from F3296
