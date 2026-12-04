def RootFinder__CheckLowerUpperBracket(p_RootFinderData: DataRootFinder__RootFinderDataType, var p_X: Float64) raises -> Bool:
        var CheckLowerUpperBracket: Bool
    
        if p_RootFinderData.LowerPoint.DefinedFlag:
            if p_X < p_RootFinderData.LowerPoint.X:
                CheckLowerUpperBracket = False
                return CheckLowerUpperBracket
    
        if p_RootFinderData.UpperPoint.DefinedFlag:
            if p_X > p_RootFinderData.UpperPoint.X:
                CheckLowerUpperBracket = False
                return CheckLowerUpperBracket
    
        CheckLowerUpperBracket = True
    
        return CheckLowerUpperBracket
# from F5249
