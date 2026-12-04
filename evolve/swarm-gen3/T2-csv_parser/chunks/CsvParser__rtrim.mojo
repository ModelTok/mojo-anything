from emberjson import Array, Object, Value

@staticmethod
def rtrim(str: String) raises -> String:
    if str.byte_length() == 0:
        return str
    var last = -1
    for i in range(str.byte_length()):
        var b = str.as_bytes()[i]
        if b != 32 and b != 9:
            last = i
    if last == -1:
        return String()
    if last + 1 < str.byte_length():
        return String(str[byte=0:last + 1])
    return str
