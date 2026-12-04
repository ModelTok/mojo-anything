from std.optional import Optional

struct Batch(Copyable, Movable):
    var function: String
    var param: String

    def __init__(out self, function: String, param: String):
        self.function = function
        self.param = param

def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx < 0:
        return None
    var func = String(spec[byte=0:idx])
    var param = String(spec[byte=idx + 1:])
    return Some(Batch(String(func.strip()), String(param.strip())))

def pascal(name: String) -> String:
    var out = String()
    var up = True
    for c in name:
        if c == "_" or c == "-":
            up = True
        elif up:
            out += String(c.upper())
            up = False
        else:
            out += String(c)
    return out
