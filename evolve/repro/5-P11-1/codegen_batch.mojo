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
    var function = String(spec[byte=0:idx])
    var param = String(spec[byte = idx + 1 :])
    return Batch(
        String(function.strip()),
        String(param.strip()),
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
