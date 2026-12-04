from std.math import isnan, isinf


def _parse_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
        if s.byte_length() == 1:
            return False
    for j in range(i, s.byte_length()):
        var b = s.as_bytes()[j]
        if b < 48 or b > 57:
            return False
    try:
        _ = atol(s)
    except:
        return False
    return True


def _parse_f64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    var digits = 0
    var dot = False
    var exp = False
    var exp_digits = 0
    var exp_sign = False
    while i < n:
        var b = s.as_bytes()[i]
        if b >= 48 and b <= 57:
            if exp:
                exp_digits += 1
            else:
                digits += 1
        elif b == 46:
            if dot or exp:
                return False
            dot = True
        elif b == 101 or b == 69:
            if exp or digits == 0:
                return False
            exp = True
        elif b == 43 or b == 45:
            if not exp or exp_sign or exp_digits > 0:
                return False
            exp_sign = True
        else:
            return False
        i += 1
    if digits == 0:
        return False
    if exp and exp_digits == 0:
        return False
    return True


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    if _parse_i64(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _parse_f64(digits):
        return digits if digits.find(".") >= 0 else digits + "_f64"
    if d.byte_length() == 0:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    if d.byte_length() < 2 or d.as_bytes()[d.byte_length() - 1] != q:
        return None
    var inner = String(d[byte=1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
