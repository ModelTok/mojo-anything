@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx == -1:
        return None
    return Batch(String(spec[byte=0:idx].strip()), String(spec[byte=idx + 1:].strip()))

def pascal(name: String) -> String:
    var out = String()
    var up = True
    for c in name.codepoints():
        var ch = String(c)
        if ch == "_" or ch == "-":
            up = True
        elif up:
            out += ch.upper()
            up = False
        else:
            out += ch
    return out^
