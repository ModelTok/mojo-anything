def Convect__CalcFisherPedersenCeilDiffuserWalls(mut p_state: EnergyPlusData, var p_ACH: Float64, var p_Tsurf: Float64, var p_Tair: Float64, var p_cosTilt: Float64, var p_humRat: Float64, var p_height: Float64, var p_isWindow: Bool) raises -> Float64:
        if p_ACH >= 3.0:
            return 1.208 + 1.012 * libm_pow(p_ACH, 0.604)
        var Hforced: Float64 = 3.17299636062606
        return Convect__CalcFisherPedersenCeilDiffuserNatConv(p_state, Hforced, p_ACH, p_Tsurf, p_Tair, p_cosTilt, p_humRat, p_height, p_isWindow)
# from F3286
