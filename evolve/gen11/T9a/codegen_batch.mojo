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
    var function = String(spec[byte=0:idx].strip())
    var param = String(spec[byte=idx + 1:].strip())
    return Batch(function, param)


def pascal(name: String) -> String:
    var res = ""
    var up = True
    for c in name.codepoints():
        if c == 95 or c == 45:
            up = True
        elif up:
            res = res + String(chr(c)).upper()
            up = False
        else:
            res = res + String(chr(c))
    return res
