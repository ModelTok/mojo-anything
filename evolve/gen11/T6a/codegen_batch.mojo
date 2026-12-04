@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var i = spec.find(":")
    if i == -1:
        return None
    return Batch(String(String(spec[byte=0:i]).strip()), String(String(spec[byte=i + 1:]).strip()))

def pascal(name: String) -> String:
    var out = ""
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
