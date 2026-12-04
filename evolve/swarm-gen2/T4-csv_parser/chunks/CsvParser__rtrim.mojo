from emberjson import Array, Object, Value

def rtrim(str: String) raises -> String:
    var whitespace = " \t"
    if str.byte_length() == 0:
        return str
    var index = -1
    var i = str.byte_length() - 1
    while i >= 0:
        if whitespace.find(String(str[byte=i:i+1])) == -1:
            index = i
            break
        i -= 1
    if index == -1:
        return String(str[byte=0:0])
    if index + 1 < str.byte_length():
        return String(str[byte=0:index+1])
    return str
