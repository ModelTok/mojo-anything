struct Batch(Copyable, Movable):
    var function: String
    var param: String

    def __init__(out self, function: String, param: String):
        self.function = function
        self.param = param


def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx == -1:
        return None
    return Batch(spec[0:idx].strip(), spec[idx + 1 :].strip())


def pascal(name: String) -> String:
    var out = String()
    var up = True
    for i in range(name.byte_length()):
        var b = Int(name[byte=i])
        if b == 95 or b == 45:
            up = True
        elif up:
            if b >= 97 and b <= 122:
                b -= 32
            out += chr(b)
            up = False
        else:
            out += chr(b)
    return out
