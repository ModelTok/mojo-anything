from std.string import String
from std.collections import Optional

struct Batch(Copyable, Movable):
    var function: String
    var param: String

    fn __init__(out self, function: String, param: String):
        self.function = function
        self.param = param

    fn __copyinit__(out self, existing: Self):
        self.function = existing.function
        self.param = existing.param

    fn __moveinit__(out self, deinit existing: Self):
        self.function = existing.function^
        self.param = existing.param^


def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(":")
    if idx < 0:
        return None
    var function = spec[:idx].strip()
    var param = spec[idx + 1 :].strip()
    return Batch(function, param)


def pascal(name: String) -> String:
    var out = String()
    var up = True
    for ch in name:
        var c = ch[]
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
    return out^
