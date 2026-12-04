@staticmethod
def rtrim(str: String) raises -> String:
    var b = str.as_bytes()
    if len(b) == 0:
        return String("")
    # find_last_not_of(" \t\0")
    var index = len(b) - 1
    while index >= 0 and (b[index] == 32 or b[index] == 9 or b[index] == 0):
        index -= 1
    if index < 0:
        return String("")
    if index + 1 < len(b):
        return String(str[byte = 0 : index + 1])
    return str
