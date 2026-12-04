def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None

    var digits = String()
    for c in d.codepoints():
        if String(c) != "_":
            digits += String(c)

    var is_int = True
    var n = digits.byte_length()
    var start = 0
    if n > 0 and (digits.as_bytes()[0] == 45 or digits.as_bytes()[0] == 43):
        start = 1
    if start >= n:
        is_int = False
    for i in range(start, n):
        var b = digits.as_bytes()[i]
        if b < 48 or b > 57:
            is_int = False
            break
    if is_int:
        try:
            _ = atol(digits)
            return digits
        except:
            pass

    var has_dot = digits.find(".") >= 0
    var has_e = digits.find("e") >= 0
    if has_dot or has_e:
        try:
            _ = atof(digits)
            if has_dot:
                return digits
            return digits + "_f64"
        except:
            pass

    if d.byte_length() < 2:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    var last = d.as_bytes()[d.byte_length() - 1]
    if last != q:
        return None
    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
