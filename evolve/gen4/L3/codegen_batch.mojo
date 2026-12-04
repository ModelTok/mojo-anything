struct Batch:
    var function: String
    var param: String

def parse_batch(spec: String) -> Optional[Batch]:
    var pos = spec.find(":")
    if pos == -1:
        return None
    var b = Batch()
    b.function = String(spec[byte=0:pos].strip())
    b.param = String(spec[byte=pos+1:].strip())
    return Some(b)

def pascal(name: String) -> String:
    var out = String("")
    var up = True
    for i in range(name.byte_length()):
        var c = name[byte=i]
        if c == 95 or c == 45:
            up = True
        elif up:
            var upper_c = c
            if c >= 97 and c <= 122:
                upper_c = c - 32
            out = out + String(upper_c)
            up = False
        else:
            out = out + String(c)
    return out
