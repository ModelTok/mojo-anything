from std.collections import Optional


@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String


def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx < 0:
        return Optional[Batch](None)
    var function = String(spec[byte=0:idx].strip())
    var param = String(spec[byte=idx + 1:spec.byte_length()].strip())
    return Optional[Batch](Batch(function, param))


def pascal(name: String) -> String:
    var out = String("")
    var up = True
    for c in name.codepoints():
        if String(c) == "_" or String(c) == "-":
            up = True
        elif up:
            out += String(String(c).upper())
            up = False
        else:
            out += String(c)
    return out
