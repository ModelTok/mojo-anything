from collections import Optional
from string import String

struct Batch(Copyable, Movable):
    var function: String
    var param: String

    fn __init__(inout self, function: String, param: String):
        self.function = function
        self.param = param

    fn __copyinit__(inout self, other: Batch):
        self.function = other.function
        self.param = other.param

    fn __moveinit__(inout self, owned other: Batch):
        self.function = other.function^
        self.param = other.param^

fn parse_batch(spec: String) -> Optional[Batch]:
    var idx: Int = -1
    for i in range(len(spec)):
        if spec[i] == ":":
            idx = i
            break
    if idx == -1:
        return Optional[Batch]()
    var function = spec[0:idx].strip()
    var param = spec[idx + 1:len(spec)].strip()
    return Optional[Batch](Batch(function, param))

fn pascal(name: String) -> String:
    var out = String("")
    var up = True
    for i in range(len(name)):
        var c = name[i]
        if c == "_" or c == "-":
            up = True
        elif up:
            out += c.upper()
            up = False
        else:
            out += c
    return out
