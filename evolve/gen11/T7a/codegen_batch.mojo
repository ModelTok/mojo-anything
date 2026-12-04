struct Batch(Copyable, Movable):
    var function: String
    var param: String

@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var index = spec.find(":")
    if index < 0:
        return None
    var function = String(spec[byte=0:index].strip())
    var param = String(spec[byte=index + 1:].strip())
    return Batch(function, param)

def pascal(name: String) -> String:
    var out = ""
    var up = True
    for c in name.codepoints():
        if c == 95 or c == 45:
            up = True
        elif up:
            out += String(c).upper()
            up = False
        else:
            out += String(c)
    return out
