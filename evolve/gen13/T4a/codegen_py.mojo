def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    var is_int = True
    var body = String(digits)
    var neg = False
    if body.startswith("+") or body.startswith("-"):
        neg = body.startswith("-")
        body = String(body[byte=1:])
    if body.byte_length() == 0:
        is_int = False
    else:
        for i in range(body.byte_length()):
            var c = body.as_bytes()[i]
            if c < 48 or c > 57:
                is_int = False
                break
    if is_int:
        var ok = True
        if body.byte_length() > 1 and body.as_bytes()[0] == 48:
            ok = False
        if ok:
            try:
                var v = atol(digits)
                if neg:
                    if v > 0:
                        ok = False
                else:
                    if v < 0:
                        ok = False
            except:
                ok = False
        if ok:
            return digits
    var has_dot = digits.find(".") != -1
    var has_e = digits.find("e") != -1
    if has_dot or has_e:
        var ok = True
        var seen_digit = False
        var seen_dot = False
        var seen_e = False
        var i = 0
        var n = digits.byte_length()
        if n > 0 and (digits.as_bytes()[0] == 43 or digits.as_bytes()[0] == 45):
            i = 1
        if i >= n:
            ok = False
        while ok and i < n:
            var c = digits.as_bytes()[i]
            if c >= 48 and c <= 57:
                seen_digit = True
            elif c == 46:
                if seen_dot or seen_e:
                    ok = False
                seen_dot = True
            elif c == 101:
                if seen_e or not seen_digit:
                    ok = False
                seen_e = True
                seen_digit = False
                if i + 1 < n and (digits.as_bytes()[i + 1] == 43 or digits.as_bytes()[i + 1] == 45):
                    i += 1
            else:
                ok = False
            i += 1
        if ok and not seen_digit:
            ok = False
        if ok:
            if has_dot:
                return digits
            return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    if d.byte_length() < 2:
        return None
    if d.as_bytes()[d.byte_length() - 1] != q:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    return "String::from(\"" + inner + "\")"
