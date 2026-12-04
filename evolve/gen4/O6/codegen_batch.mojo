from std.collections import Optional


struct Batch(Copyable, Movable):
    var function: String
    var param: String


def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx == -1:
        return None
    return Batch(function=String(String(spec[byte=0:idx]).strip()), param=String(String(spec[byte=idx + 1:]).strip()))


def pascal(name: String) -> String:
    var out = String()
    var up = True
    for i in range(name.byte_length()):
        var c = String(name[byte=i])
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
    return out
