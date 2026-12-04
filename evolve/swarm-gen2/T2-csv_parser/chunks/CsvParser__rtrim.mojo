from emberjson import Array, Object, Value

def rtrim(str: String) raises -> String:
    if str.byte_length() == 0:
        return str
    var i = str.byte_length() - 1
    while i >= 0:
        var b = str.as_bytes()[i]
        if b != 32 and b != 9:
            break
        i -= 1
    if i < 0:
        return String()
    return String(str[byte=0:i + 1])
