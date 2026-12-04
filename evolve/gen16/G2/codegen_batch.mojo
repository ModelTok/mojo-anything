def parse_batch(spec: String) -> Optional[Batch]:
    var parts = spec.split(":")
    if parts.len() >= 2:
        var function = String(parts[0].strip())
        var param = String(parts[1].strip())
        return Batch(function, param)
    return None

def pascal(name: String) -> String:
    var out = ""
    var up = True
    for c in name.codepoints():
        var char = String(c)
        if char == "_" or char == "-":
            up = True
        elif up:
            out = out + char.upper()
            up = False
        else:
            out = out + char
    return out
