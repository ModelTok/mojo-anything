struct Batch(Copyable, Movable):
    var function: String
    var param: String

    def __init__(out self, function: String, param: String):
        self.function = function
        self.param = param


def parse_batch(spec: String) -> Optional[Batch]:
    var parts = spec.split(":", max_splits=1)
    if len(parts) != 2:
        return None
    return Batch(parts[0].strip(), parts[1].strip())


def pascal(name: String) -> String:
    var out = String()
    var up = True
    for c in name:
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
    return out
