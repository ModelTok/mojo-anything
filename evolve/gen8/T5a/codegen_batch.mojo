@fieldwise_init
struct Batch(Copyable, Movable):
    function: String
    param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var i = spec.find(":")
    if i < 0:
        return None
    var function = String(String(spec[byte=0:byte=i]).strip())
    var param = String(String(spec[byte=i + 1:]).strip())
    return Optional[Batch].some(Batch(function=function, param=param))

def pascal(name: String) -> String:
    var out = ""
    var up = True
    var i = 0
    while i < name.byte_length():
        var b = name[i]
        if b == 95 or b == 45:
            up = True
        elif up:
            out += String(String(name[byte=i:byte=i + 1]).upper())
            up = False
        else:
            out += String(name[byte=i:byte=i + 1])
        i += 1
    return out
