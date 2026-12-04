comptime Batch = struct Batch(Copyable, Movable):
    var function: String
    var param: String
    def __init__(out self, function: String, param: String):
        self.function = function
        self.param = param

def parse_batch(spec: String) -> Optional[Batch]:
    var idx = spec.find(':')
    if idx == -1:
        return None
    var f = String(spec[byte=0:idx])
    var p = String(spec[byte=idx+1:spec.byte_length()])
    var f_trim = String(f.strip())
    var p_trim = String(p.strip())
    return Some(Batch(f_trim, p_trim))

def pascal(name: String) -> String:
    var out = String("")
    var up = True
    var b = name.as_bytes()
    for i in range(b.byte_length()):
        var c = b[i]
        if c == 95 or c == 45:
            up = True
        elif up:
            out += String(c)
            up = False
        else:
            out += String(c)
    return out
