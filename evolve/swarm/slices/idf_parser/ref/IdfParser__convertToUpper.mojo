@staticmethod
def convertToUpper(str: String) raises -> String:
    # ASCII only, which is fine: bytes outside a-z are kept, so UTF-8 stays whole.
    var b = str.as_bytes()
    var out = String("")
    var start = 0
    for i in range(len(b)):
        var c = b[i]
        if c >= 97 and c <= 122:
            out += String(str[byte=start:i])
            out += chr(Int(c ^ 0x20))
            start = i + 1
    out += String(str[byte = start : len(b)])
    return out
