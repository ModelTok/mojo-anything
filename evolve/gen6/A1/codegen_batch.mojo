from std.collections import Optional


struct Batch(Copyable, Movable):
    var function: String
    var param: String

    def __init__(out self, function: String, param: String):
        self.function = function
        self.param = param


def parse_batch(spec: String) -> Optional[Batch]:
    var i = spec.find(":")
    if i < 0:
        return None
    return Batch(
        String(spec[byte=:i].strip()),
        String(spec[byte = i + 1 :].strip()),
    )


def pascal(name: String) -> String:
    var out = String()
    var up = True
    for c in name.codepoints():
        var s = String(c)
        if s == "_" or s == "-":
            up = True
        elif up:
            out += s.upper()
            up = False
        else:
            out += s
    return out
