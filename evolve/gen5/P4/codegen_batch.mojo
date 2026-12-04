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
    var idx = -1
    var i = 0
    var n = len(spec)
    while i < n:
        if String(spec[i : i + 1]) == ":":
            idx = i
            break
        i += 1
    if idx < 0:
        return None
    return Batch(String(spec[:idx]).strip(), String(spec[idx + 1 :]).strip())

def pascal(name: String) -> String:
    var out = String()
    var up = True
    var i = 0
    var n = len(name)
    while i < n:
        var ch = String(name[i : i + 1])
        if ch == "_" or ch == "-":
            up = True
        elif up:
            out += ch.upper()
            up = False
        else:
            out += ch
        i += 1
    return out
