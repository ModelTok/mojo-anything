from std.math import isnan, isinf

def _parse_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    var b = s.as_bytes()
    if b[0] == 43 or b[0] == 45:
        i = 1
        if s.byte_length() == 1:
            return False
    var digits = 0
    var neg = b[0] == 45
    var acc: UInt64 = 0
    var overflow = False
    while i < s.byte_length():
        var c = b[i]
        if c < 48 or c > 57:
            return False
        var d = UInt64(c - 48)
        if not overflow:
            if acc > (UInt64(9223372036854775807) - d) // 10:
                overflow = True
            else:
                acc = acc * 10 + d
        digits += 1
        i += 1
    if digits == 0:
        return False
    if overflow:
        if neg:
            return acc == UInt64(9223372036854775808)
        return False
    if neg:
        return acc <= UInt64(9223372036854775808)
    return acc <= UInt64(9223372036854775807)

def _parse_f64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var b = s.as_bytes()
    var i = 0
    if b[0] == 43 or b[0] == 45:
        i = 1
    if i >= n:
        return False
    var lower = String(s).lower()
    var lb = lower.as_bytes()
    var rest = String(lower[byte=i:n])
    if rest == "inf" or rest == "infinity" or rest == "nan":
        return True
    var mantissa_digits = 0
    var seen_dot = False
    var seen_exp = False
    var exp_digits = 0
    var exp_sign = False
    var j = i
    while j < n:
        var c = b[j]
        if c >= 48 and c <= 57:
            if seen_exp:
                exp_digits += 1
            else:
                mantissa_digits += 1
        elif c == 46:
            if seen_dot or seen_exp:
                return False
            seen_dot = True
        elif c == 101 or c == 69:
            if seen_exp or mantissa_digits == 0:
                return False
            seen_exp = True
        elif c == 43 or c == 45:
            if not seen_exp or exp_sign or exp_digits > 0:
                return False
            exp_sign = True
        else:
            return False
        j += 1
    if mantissa_digits == 0:
        return False
    if seen_exp and exp_digits == 0:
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
    if (digits.find(".") != -1 or digits.find("e") != -1) and _parse_f64(digits):
        if digits.find(".") != -1:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var first = d.as_bytes()[0]
    if first != 34 and first != 39:
        return None
    var quote = String(d[byte=0:1])
    if not d.startswith(quote):
        return None
    if not d.endswith(quote):
        return None
    if d.byte_length() < 2:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    return "String::from(\"" + inner + "\")"
