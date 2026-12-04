def rust_literal(default: String) -> Optional[String]:
    var d = default
    while d.byte_length() > 0 and (d[0] == 32 or d[0] == 9 or d[0] == 10 or d[0] == 13):
        d = String(d[byte=1:])
    if d == "True" or d == "true":
        return Some("true")
    if d == "False" or d == "false":
        return Some("false")
    if d == "None":
        return None
    var digits = String()
    for c in d.codepoints():
        var s = String(c)
        if s != "_":
            digits += s
    try:
        _ = atol(digits)
        return Some(digits)
    except:
        pass
    if digits.contains(".") or digits.contains("e"):
        try:
            _ = Float64(digits)
            if digits.contains("."):
                return Some(digits)
            return Some(digits + "_f64")
        except:
            pass
    var q = d[0]
    if q != 34 and q != 39:
        return None
    var inner = d[byte=1:d.byte_length()-1]
    if inner.contains("\\") or inner.contains("\"") or inner.contains("'"):
        return None
    return Some("String::from(\"" + inner + "\")")
