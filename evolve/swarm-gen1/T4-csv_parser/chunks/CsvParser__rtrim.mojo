from emberjson import Array, Object, Value

@staticmethod
def rtrim(str: String) raises -> String:
    if str.byte_length() == 0:
        return str
    var index = str.byte_length() - 1
    while index >= 0 and (str.as_bytes()[index] == 32 or str.as_bytes()[index] == 9):
        index -= 1
    if index < 0:
        return String()
    if index + 1 < str.byte_length():
        return String(str[byte=0:index + 1])
    return str
