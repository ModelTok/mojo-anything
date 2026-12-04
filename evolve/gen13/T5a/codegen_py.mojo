from std.math import isnan, isinf


def _parse_i64(s: String) -> Optional[Int]:
    if s.byte_length() == 0:
        return None
    var i = 0
    if s.as_bytes()[0] == 45 or s.as_bytes()[0] == 43:
        i = 1
    if i >= s.byte_length():
        return None
    for j in range(i, s.byte_length()):
        var b = s.as_bytes()[j]
        if b < 48 or b > 57:
            return None
    try:
        return atol(s)
    except:
        return None


def _parse_f64(s: String) -> Optional[Float64]:
    if s.byte_length() == 0:
        return None
    var i = 0
    if s.as_bytes()[0] == 45 or s.as_bytes()[0] == 43:
        i = 1
    var digits = 0
    var dots = 0
    var exp_digits = 0
    var seen_exp = False
    while i < s.byte_length():
        var b = s.as_bytes()[i]
        if b >= 48 and b <= 57:
            if seen_exp:
                exp_digits += 1
            else:
                digits += 1
        elif b == 46:
            if seen_exp or dots > 0:
                return None
            dots += 1
        elif b == 101 or b == 69:
            if seen_exp or digits == 0:
                return None
            seen_exp = True
            if i + 1 < s.byte_length() and (s.as_bytes()[i + 1] == 45 or s.as_bytes()[i + 1] == 43):
                i += 1
        else:
            return None
        i += 1
    if digits == 0:
        return None
    if seen_exp and exp_digits == 0:
        return None
    try:
        var v = atof(s)
        if isnan(v):
            return None
        return v
    except:
        return None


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
        if digits.find(".") >= 0:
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
    var inner = String(d[byte=1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
