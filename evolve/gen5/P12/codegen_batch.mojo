from collections import Optional


@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String


def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx < 0:
        return Optional[Batch]()
    var function = String(spec[:idx]).strip()
    var param = String(spec[idx + 1:]).strip()
    return Optional[Batch](Batch(String(function), String(param)))


def pascal(name: String) -> String:
    var out = String("")
    var up = True
    for c in name.codepoint_slices():
        var ch = String(c)
        if ch == "_" or ch == "-":
            up = True
        elif up:
            out += ch.upper()
            up = False
        else:
            out += ch
    return out
