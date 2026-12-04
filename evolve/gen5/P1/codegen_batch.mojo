@fieldwise_init
struct Batch(Copyable, Movable):
    var function: String
    var param: String


def parse_batch(spec: String) -> Optional[Batch]:
    var delim = spec.find(":")
    if delim == -1:
        return Optional[Batch]()
    return Optional[Batch](
        Batch(String(spec[:delim].strip()), String(spec[delim + 1:].strip()))
    )


def pascal(name: String) -> String:
    var out = String()
    var up = True
    for codepoint in name.codepoints():
        var c = String(codepoint)
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
    return out^
