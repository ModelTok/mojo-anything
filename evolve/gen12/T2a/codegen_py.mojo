def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    try:
        _ = atol(digits)
        return digits
    except:
        pass
    if digits.find(".") >= 0 or digits.find("e") >= 0:
        try:
            _ = atof(digits)
            if digits.find(".") >= 0:
                return digits
            return digits + "_f64"
        except:
            pass
    if d.byte_length() == 0:
        return None
    var quote = d.as_bytes()[0]
    if quote != 34 and quote != 39:
        return None
    if d.byte_length() < 2:
        return None
    if d.as_bytes()[d.byte_length() - 1] != quote:
        return None
    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
