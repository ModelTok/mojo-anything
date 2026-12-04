def Convect__CalcMoWITTForcedLeeward(var p_WindAtZ: Float64) raises -> Float64:
        var wind_fac: Float64 = 3.55
        var wind_exp: Float64 = 0.617
        return wind_fac * libm_pow(p_WindAtZ, wind_exp)
# from F3334
