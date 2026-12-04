from std.collections import Optional

struct Batch(Copyable, Movable):
    var function: String
    var param: String

    def __init__(out self, function: String, param: String):
        self.function = function
        self.param = param

    def __copyinit__(out self, other: Self):
        self.function = other.function
        self.param = other.param

    def __moveinit__(out self, deinit other: Self):
        self.function = other.function^
        self.param = other.param^


def parse_batch(spec: String) -> Optional[Batch]:
    var parts = spec.split(":", 1)
    if len(parts) != 2:
        return None
    return Optional(Batch(parts[0].strip(), parts[1].strip()))


def pascal(name: String) -> String:
    var out = String()
    var up = True
    for c in name.codepoint_slices():
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
    return out
