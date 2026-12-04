from stdlib import atol, atof


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = d.replace("_", "")
    try:
        var _ = atol(digits)
        return digits
    except:
        pass
    if digits.find(".") >= 0 or digits.find("e") >= 0:
        try:
            var _ = atof(digits)
            if digits.find(".") >= 0:
                return digits
            return digits + "_f64"
        except:
            pass
    if d.byte_length() == 0:
        return None
    var quote = String(d[byte=0:1])
    if quote != "\"" and quote != "'":
        return None
    if d.byte_length() < 2:
        return None
    if String(d[byte = d.byte_length() - 1 :]) != quote:
        return None
    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
