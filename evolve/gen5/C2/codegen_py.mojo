def _is_i64(s: String) -> Bool:
    var start = 0
    var negative = False
    if s.byte_length() == 0:
        return False
    if s.as_bytes()[0] == 45:
        negative = True
        start = 1
    elif s.as_bytes()[0] == 43:
        start = 1
    if start >= s.byte_length():
        return False
    for i in range(start, s.byte_length()):
        var b = s.as_bytes()[i]
        if b < 48 or b > 57:
            return False
    var z = start
    while z < s.byte_length() - 1 and s.as_bytes()[z] == 48:
        z += 1
    var n = s.byte_length() - z
    var limit = "9223372036854775807"
    if negative:
        limit = "9223372036854775808"
    if n > limit.byte_length():
        return False
    if n == limit.byte_length():
        for k in range(n):
            var a = s.as_bytes()[z + k]
            var b = limit.as_bytes()[k]
            if a < b:
                return True
            if a > b:
                return False
    return True


def _is_f64(s: String) -> Bool:
    var i = 0
    var mantissa_digits = 0
    if s.byte_length() == 0:
        return False
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    while i < s.byte_length() and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
        mantissa_digits += 1
        i += 1
    if i < s.byte_length() and s.as_bytes()[i] == 46:
        i += 1
        while i < s.byte_length() and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
            mantissa_digits += 1
            i += 1
    if mantissa_digits == 0:
        return False
    if i < s.byte_length() and (s.as_bytes()[i] == 101 or s.as_bytes()[i] == 69):
        i += 1
        if i < s.byte_length() and (s.as_bytes()[i] == 43 or s.as_bytes()[i] == 45):
            i += 1
        var exponent_digits = 0
        while i < s.byte_length() and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
            exponent_digits += 1
            i += 1
        if exponent_digits == 0:
            return False
    return i == s.byte_length()


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    if _is_i64(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_f64(digits):
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var quote = d.as_bytes()[0]
    if quote != 34 and quote != 39:
        return None
    if d.byte_length() < 2:
        return None
    if d.as_bytes()[d.byte_length() - 1] != quote:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
