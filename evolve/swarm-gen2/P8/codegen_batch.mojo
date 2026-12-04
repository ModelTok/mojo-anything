@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx == -1:
        return None
    return Batch(String(String(spec[byte=0:idx]).strip()), String(String(spec[byte=idx + 1:]).strip()))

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
    return out^
