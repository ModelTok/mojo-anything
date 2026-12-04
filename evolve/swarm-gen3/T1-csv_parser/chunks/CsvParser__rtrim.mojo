from emberjson import Array, Object, Value

@staticmethod
def rtrim(str: String) raises -> String:
    if str.byte_length() == 0:
        return str
    var index = -1
    var i = str.byte_length() - 1
    while i >= 0:
        var b = str.as_bytes()[i]
        if b != 32 and b != 9:
            index = i
            break
        i -= 1
    if index == -1:
        return String()
    if index + 1 < str.byte_length():
        return String(str[byte=0:index + 1])
    return str
