from std.collections import Optional


struct Batch(Copyable, Movable):
    var function: String
    var param: String

    def __init__(out self, function: String, param: String):
        self.function = function
        self.param = param


def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx < 0:
        return Optional[Batch]()
    var function = String(spec[byte=0:idx].strip())
    var param = String(spec[byte=idx + 1:spec.byte_length()].strip())
    return Optional[Batch](Batch(function, param))


def pascal(name: String) -> String:
    var out = String("")
    var up = True
    for c in name.codepoint_slices():
        if c == "_" or c == "-":
            up = True
        elif up:
            out += String(c).upper()
            up = False
        else:
            out += String(c)
    return out
