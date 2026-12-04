@fieldwise_init
struct Batch(Copyable, Movable):
    function: String
    param: String


def parse_batch(spec: String) -> Optional[Batch]:
    var i = spec.find(":")
    if i < 0:
        return None
    return Batch(String(spec[:i].strip()), String(spec[i + 1:].strip()))


def pascal(name: String) -> String:
    var out = ""
    var up = True
    for c in name:
        if c == '_' or c == '-':
            up = True
        elif up:
            if c >= 97 and c <= 122:
                out += chr(Int(c) - 32)
            else:
                out += chr(Int(c))
            up = False
        else:
            out += chr(Int(c))
    return out
