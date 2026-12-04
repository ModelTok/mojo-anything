struct Batch(Copyable, Movable):
    var function: String
    var param: String

    fn __init__(inout self, function: String, param: String):
        self.function = function
        self.param = param

    fn __copyinit__(inout self, existing: Self):
        self.function = existing.function.copy()
        self.param = existing.param.copy()

    fn __moveinit__(inout self, owned existing: Self):
        self.function = existing.function^
        self.param = existing.param^

def parse_batch(spec: String) -> Optional[Batch]:
    var colon = spec.find(":")
    if colon == -1:
        return None
    return Batch(String(String(spec[byte=0:colon]).strip()), String(String(spec[byte=colon + 1:spec.byte_length()]).strip()))

def pascal(name: String) -> String:
    var out: String = ""
    var up = True
    for i in range(name.byte_length()):
        var c = String(name[byte=i:i + 1])
        if c == "_" or c == "-":
            up = True
        elif up:
            out += upper_ascii(c)
            up = False
        else:
            out += c
    return out

def upper_ascii(c: String) -> String:
    if c >= "a" and c <= "z":
        return String(chr(ord(c) - 32))
    return c
