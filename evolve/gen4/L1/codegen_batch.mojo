struct Batch(Copyable, Movable):
    var function: String
    var param: String

def parse_batch(spec: String) -> None:
    var idx = spec.find(":")
    if idx == -1:
        return
    var func = String(spec[byte=0:idx].strip())
    var param = String(spec[byte=idx+1:spec.byte_length()].strip())
    var b = Batch()
    b.function = func
    b.param = param
    return b

def pascal(name: String) -> String:
    var out = ""
    var up = True
    for c in name:
        if c == "_" or c == "-":
            up = True
        elif up:
            if c >= "a" and c <= "z":
                out = out + chr(ord(c) - 32)
            else:
                out = out + c
            up = False
        else:
            out = out + c
    return out
