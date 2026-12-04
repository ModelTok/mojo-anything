def WindowEquivalentLayer__IS_SWP(mut p_state: EnergyPlusData, p_L: DataWindowEquivalentLayer__CFSLAYER, mut p_LSWP: DataWindowEquivalentLayer__CFSSWP, var p_THETA: Float64) raises -> Bool:
        if p_L.LTYPE != DataWindowEquivalentLayer__LayerType.INSCRN:
            return False
    
        var RHOFF_BT0: Float64 = p_L.SWP_MAT.RHOSFBB + p_L.SWP_MAT.RHOSFBD
        var RHOBF_BT0: Float64 = p_L.SWP_MAT.RHOSBBB + p_L.SWP_MAT.RHOSBBD
    
        var TAUFF_BT0: Float64 = p_L.SWP_MAT.TAUSFBB + p_L.SWP_MAT.TAUSFBD
        var TAUBF_BT0: Float64 = p_L.SWP_MAT.TAUSBBB + p_L.SWP_MAT.TAUSBBD
    
        WindowEquivalentLayer__IS_BEAM(p_state, p_THETA, RHOFF_BT0, TAUFF_BT0, p_L.SWP_MAT.TAUSFBB, p_LSWP.RHOSFBD, p_LSWP.TAUSFBB, p_LSWP.TAUSFBD)
    
        WindowEquivalentLayer__IS_BEAM(p_state, p_THETA, RHOBF_BT0, TAUBF_BT0, p_L.SWP_MAT.TAUSBBB, p_LSWP.RHOSBBD, p_LSWP.TAUSBBB, p_LSWP.TAUSBBD)
    
        return True
# from F6278
