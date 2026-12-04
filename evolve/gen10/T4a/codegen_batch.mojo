from std.collections import Optional

struct Batch(Copyable, Movable):
    var function: String
    var param: String

    def __init__(out self, function: String, param: String):
        self.function = function^
        self.param = param^

def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx == -1:
        return None
    var function = String(spec[byte=0:idx].strip())
    var param = String(spec[byte=idx + 1:spec.byte_length()].strip())
    return Batch(function^, param^)

def pascal(name: String) -> String:
    var out = String()
    var up = True
    var i = 0
    var n = name.byte_length()
    while i < n:
        var c = String(name[byte=i:i + 1])
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
        i += 1
    return out^
