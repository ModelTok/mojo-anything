@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String


def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx == -1:
        return None
    var function = String(String(spec[byte=0:idx]).strip())
    var param = String(String(spec[byte=idx + 1:]).strip())
    return Batch(function, param)


def pascal(name: String) -> String:
    var out = String("")
    var up = True
    for c in name.codepoints():
        var s = String(c)
        if s == "_" or s == "-":
            up = True
        elif up:
            out += String(s.upper())
            up = False
        else:
            out += s
    return out
