@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var colon = spec.find(":")
    if colon < 0:
        return None
    return Batch(String(spec[byte=0:colon].strip()), String(spec[byte=colon + 1:].strip()))

def pascal(name: String) -> String:
    var out = ""
    var up = true
    for c in name.codepoints():
        if c == 95 or c == 45:
            up = true
        elif up:
            out += String(c).upper()
            up = false
        else:
            out += String(c)
    return out
