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
        _ = int(digits)
        return digits
    except:
        pass
    if (digits.find(".") >= 0 or digits.find("e") >= 0):
        try:
            _ = float(digits)
            if digits.find(".") >= 0:
                return digits
            return digits + "_f64"
        except:
            pass
    if d.byte_length() == 0:
        return None
    var q = d[0]
    if q != '"' and q != "'":
        return None
    if d.byte_length() < 2:
        return None
    if d[d.byte_length() - 1] != q:
        return None
    var inner = String(d[1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find('"') >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
