from std.collections import Optional

@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var i = spec.find(":")
    if i == -1:
        return None
    return Batch(String(String(spec[byte=0:i]).strip()), String(String(spec[byte=i + 1:]).strip()))

def pascal(name: String) -> String:
    var out = String()
    var up = True
    for i in range(name.byte_length()):
        var c = String(name[byte=i:i + 1])
        if c == "_" or c == "-":
            up = True
        elif up:
            out += String(c.upper())
            up = False
        else:
            out += c
    return out
