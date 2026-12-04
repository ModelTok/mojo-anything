def Convect__CalcFisherPedersenCeilDiffuserCeiling(mut p_state: EnergyPlusData, var p_ACH: Float64, var p_Tsurf: Float64, var p_Tair: Float64, var p_cosTilt: Float64, var p_humRat: Float64, var p_height: Float64, var p_isWindow: Bool) raises -> Float64:
        if p_ACH >= 3.0:
            return 2.234 + 4.099 * libm_pow(p_ACH, 0.503)
        var Hforced: Float64 = 9.35711423763866
        return Convect__CalcFisherPedersenCeilDiffuserNatConv(p_state, Hforced, p_ACH, p_Tsurf, p_Tair, p_cosTilt, p_humRat, p_height, p_isWindow)
# from F3286
