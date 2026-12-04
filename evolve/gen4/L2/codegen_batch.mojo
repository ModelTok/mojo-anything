struct Batch:
    var function: String
    var param: String

def parse_batch(spec: String) -> Batch|None:
    var parts = spec.split(":")
    if parts.byte_length() < 2:
        return None
    var b = Batch()
    b.function = String(parts[0].strip())
    b.param = String(parts[1].strip())
    return b

def pascal(name: String) -> String:
    var out: String = ""
    var up: bool = True
    for i in range(name.byte_length()):
        var c = name[i]
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
    return out
