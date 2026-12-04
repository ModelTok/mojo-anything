def PurchasedAirManager__GetPurchasedAirMixedAirHumRat(mut p_state: EnergyPlusData, var p_PurchAirNum: Int32) raises -> Float64:
        if p_state.dataPurchasedAirMgr.value()[].GetPurchAirInputFlag:
            PurchasedAirManager__GetPurchasedAir(p_state)
            p_state.dataPurchasedAirMgr.value()[].GetPurchAirInputFlag = False
        return p_state.dataPurchasedAirMgr.value()[].PurchAir[Int(p_PurchAirNum)].MixedAirHumRat
# from F5144
