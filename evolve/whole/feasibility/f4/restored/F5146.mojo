def PurchasedAirManager__GetPurchasedAirReturnAirNode(mut p_state: EnergyPlusData, var p_PurchAirNum: Int32) raises -> Int32:
        if p_state.dataPurchasedAirMgr.value()[].GetPurchAirInputFlag:
            PurchasedAirManager__GetPurchasedAir(p_state)
            p_state.dataPurchasedAirMgr.value()[].GetPurchAirInputFlag = False
    
        var GetPurchasedAirReturnAirNode: Int32 = 0
        if p_PurchAirNum > 0 and p_PurchAirNum <= p_state.dataPurchasedAirMgr.value()[].NumPurchAir:
            GetPurchasedAirReturnAirNode = p_state.dataPurchasedAirMgr.value()[].PurchAir[Int(p_PurchAirNum)].ZoneRecircAirNodeNum
    
        return GetPurchasedAirReturnAirNode
# from F5145
