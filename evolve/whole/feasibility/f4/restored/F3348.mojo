def Convect__CalcEmmelRoof(var p_WindAt10m: Float64, var p_WindDir: Float64, var p_LongAxisOutwardAzimuth: Float64) raises -> Float64:
        var Theta: Float64 = Convect__CalcWindSurfaceTheta(p_WindDir, p_LongAxisOutwardAzimuth)
        if Theta <= 22.5:
            return 5.11 * libm_pow(p_WindAt10m, 0.78)
        if Theta <= 67.5:
            return 4.60 * libm_pow(p_WindAt10m, 0.79)
        if Theta <= 112.5:
            return 3.67 * libm_pow(p_WindAt10m, 0.85)
        if Theta <= 157.5:
            return 4.60 * libm_pow(p_WindAt10m, 0.79)
        return 5.11 * libm_pow(p_WindAt10m, 0.78)
# from F3347
