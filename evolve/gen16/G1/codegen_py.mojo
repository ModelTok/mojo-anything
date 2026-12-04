def rust_literal(default: String) -> Optional[String]:
    var d = default
    while d.byte_length() > 0 and (d[0] == ' ' or d[0] == '\t' or d[0] == '\n' or d[0] == '\r'):
        d = String(d[byte=1:])
    if d == "True" or d == "true":
        return Some("true")
    if d == "False" or d == "false":
        return Some("false")
    if d == "None":
        return None
    var digits = String("")
    for i in range(d.byte_length()):
        if d[byte=i] == '_':
            continue
        digits += String(d[byte=i])
    try:
        _ = Int64(digits)
        return Some(digits)
    except:
        pass
    if digits.contains('.') or digits.contains('e'):
        try:
            _ = Float64(digits)
            if digits.contains('.'):
                return Some(digits)
            return Some(digits + "_f64")
        except:
            pass
    var quote = String("")
    if d.byte_length() > 0:
        if d[0] == '"' or d[0] == '\'':
            quote = String(d[0])
    if quote == "":
        return None
    var inner = d
    if inner.byte_length() > 0:
        inner = inner[1:]
    if inner.byte_length() > 0:
        inner = inner[1:]
    if inner.contains('\\') or inner.contains('"') or inner.contains("'"):
        return None
    return Some("String::from(\"" + inner + "\")")
