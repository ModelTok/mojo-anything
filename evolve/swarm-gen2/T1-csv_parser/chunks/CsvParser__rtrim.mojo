from emberjson import Array, Object, Value

def rtrim(str: String) raises -> String:
    if str.byte_length() == 0:
        return str
    var i = str.byte_length() - 1
    while i >= 0:
        var c = str[byte=i]
        if c != 32 and c != 9:
            break
        i -= 1
    return String(str[byte=0:i + 1])
