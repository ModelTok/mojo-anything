def normalizeObjectType(mut self, objectType: String) raises -> String:
    if len(objectType.as_bytes()) == 0:
        return String("")
    var key = IdfParser.convertToUpper(objectType)
    if key in self.objectTypeMap:
        return self.objectTypeMap[key]
    return String("")
