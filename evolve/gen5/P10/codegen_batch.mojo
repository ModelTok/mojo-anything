fn parse_batch(spec: String) -> Optional[Batch]:
    var parts = spec.split(":")
    if len(parts) != 2:
        return None
    return Batch(
        function=String(parts[0].strip()),
        param=String(parts[1].strip()),
    )


fn pascal(name: String) -> String:
    var out = String("")
    var up = True
    for c in name:
        if c == "_" or c == "-":
            up = True
        elif up:
            out += String(c).upper()
            up = False
        else:
            out += String(c)
    return out


struct Batch(Copyable, Movable):
    var function: String
    var param: String

    fn __init__(out self, function: String, param: String):
        self.function = function
        self.param = param
