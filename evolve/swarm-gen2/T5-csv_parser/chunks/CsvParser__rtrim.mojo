def rtrim(str: String) raises -> String:
    if str.byte_length() == 0:
        return str
    var i = str.byte_length() - 1
    while i >= 0 and (str.as_bytes()[i] == 32 or str.as_bytes()[i] == 9):
        i -= 1
    return String(str[byte=0:i + 1])
