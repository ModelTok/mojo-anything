def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = d.replace("_", "")
    var is_int = False
    try:
        var value = Int(digits)
        is_int = True
    except:
        pass
    if is_int:
        return digits
    var has_dot = digits.find(".") >= 0
    var has_exp = digits.find("e") >= 0
    if has_dot or has_exp:
        var is_float = False
        try:
            var value = Float64(digits)
            is_float = True
        except:
            pass
        if is_float:
            return digits if has_dot else digits + "_f64"
    if d.byte_length() == 0:
        return None
    var first = d.as_bytes()[0]
    if first != 34 and first != 39:
        return None
    if d.byte_length() < 2:
        return None
    var last = d.as_bytes()[d.byte_length() - 1]
    if last != first:
        return None
    var inner = d[byte=1:d.byte_length() - 1]
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
