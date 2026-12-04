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
            return digits if digits.find(".") >= 0 else digits + "_f64"
        except:
            pass
    if d.byte_length() == 0:
        return None
    var q = String(d[byte=0:1])
    if q != "\"" and q != "'":
        return None
    if d.byte_length() < 2:
        return None
    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if String(d[byte = d.byte_length() - 1 :]) != q:
        return None
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
