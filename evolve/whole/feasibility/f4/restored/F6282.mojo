def WindowEquivalentLayer__IS_SWP(mut p_state: EnergyPlusData, p_L: DataWindowEquivalentLayer__CFSLAYER, mut p_LSWP: DataWindowEquivalentLayer__CFSSWP) raises -> Bool:
        if p_L.LTYPE != DataWindowEquivalentLayer__LayerType.INSCRN:
            return False
    
        var RHOFF_BT0: Float64 = p_L.SWP_MAT.RHOSFBB + p_L.SWP_MAT.RHOSFBD
        var RHOBF_BT0: Float64 = p_L.SWP_MAT.RHOSBBB + p_L.SWP_MAT.RHOSBBD
    
        var TAUFF_BT0: Float64 = p_L.SWP_MAT.TAUSFBB + p_L.SWP_MAT.TAUSFBD
        var TAUBF_BT0: Float64 = p_L.SWP_MAT.TAUSBBB + p_L.SWP_MAT.TAUSBBD
    
        WindowEquivalentLayer__IS_DIFF(p_state, RHOFF_BT0, TAUFF_BT0, p_L.SWP_MAT.TAUSFBB, p_LSWP.RHOSFDD, p_LSWP.TAUS_DD)
        var TAUX: Float64 = 0.0
        WindowEquivalentLayer__IS_DIFF(p_state, RHOBF_BT0, TAUBF_BT0, p_L.SWP_MAT.TAUSBBB, p_LSWP.RHOSBDD, TAUX)
    
        return True
# from F6279
