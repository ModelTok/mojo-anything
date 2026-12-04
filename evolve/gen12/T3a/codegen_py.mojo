def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true": return "true"
    if d == "False" or d == "false": return "false"
    if d == "None": return None
    var digits = String("")
    for c in d.codepoints():
        var s = String(c)
        if s != "_": digits += s
    try:
        _ = atol(digits)
        return digits
    except:
        pass
    if digits.find(".") != -1 or digits.find("e") != -1:
        try:
            _ = atof(digits)
            return digits if digits.find(".") != -1 else digits + "_f64"
        except:
            pass
    if d.byte_length() == 0: return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39: return None
    if d.byte_length() < 2 or d.as_bytes()[d.byte_length() - 1] != q: return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1: return None
    return "String::from(\"" + inner + "\")"
