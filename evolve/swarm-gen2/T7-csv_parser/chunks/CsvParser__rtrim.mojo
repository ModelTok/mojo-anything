from emberjson import Array, Object, Value

def rtrim(str: String) raises -> String:
    if str.byte_length() == 0:
        return str
    var index = str.byte_length() - 1
    while index >= 0:
        var c = str[byte=index]
        if c != 32 and c != 9:
            break
        index -= 1
    if index < 0:
        return String()
    if index + 1 < str.byte_length():
        return String(str[byte=0:index + 1])
    return str
