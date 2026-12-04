def ExtendedHI__Ra_bar(var p_Tf: Float64, var p_Ta: Float64) raises -> Float64:
        var sigma: Float64 = 5.67e-8
        var epsilon: Float64 = 0.97
        var hc: Float64 = 11.6
        var phi_rad: Float64 = 0.79
        var hr: Float64 = epsilon * phi_rad * sigma * (libm_pow(p_Tf, 2.0) + libm_pow(p_Ta, 2.0)) * (p_Tf + p_Ta)
        return 1.0 / (hc + hr)
# from F3819
