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
        var dv = UInt64(Int(c) - 48)
        if not overflow:
            if acc > (UInt64(9223372036854775807) - dv) // 10:
                overflow = True
            else:
                acc = acc * 10 + dv
        digits += 1
        i += 1
    if digits == 0:
        return False
    if overflow:
        return False
    if neg:
        if acc > UInt64(9223372036854775808):
            return False
    else:
        if acc > UInt64(9223372036854775807):
            return False
    return True

def _parse_f64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var b = s.as_bytes()
    var i = 0
    if b[0] == 43 or b[0] == 45:
        i = 1
    var lower = String(s).lower()
    var rest = String(lower[byte=i:n])
    if rest == "inf" or rest == "infinity" or rest == "nan":
        return True
    var int_digits = 0
    while i < n and b[i] >= 48 and b[i] <= 57:
        int_digits += 1
        i += 1
    var frac_digits = 0
    if i < n and b[i] == 46:
        i += 1
        while i < n and b[i] >= 48 and b[i] <= 57:
            frac_digits += 1
            i += 1
    if int_digits == 0 and frac_digits == 0:
        return False
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 43 or b[i] == 45):
            i += 1
        var exp_digits = 0
        while i < n and b[i] >= 48 and b[i] <= 57:
            exp_digits += 1
            i += 1
        if exp_digits == 0:
            return False
    if i != n:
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
