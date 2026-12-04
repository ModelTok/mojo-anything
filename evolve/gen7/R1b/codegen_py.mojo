from std.collections import Optional


def _is_int(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    if n == 0:
        return False
    var i = 0
    if b[0] == 45 or b[0] == 43:
        i = 1
        if n == 1:
            return False
    while i < n:
        if b[i] < 48 or b[i] > 57:
            return False
        i += 1
    return True


def _fits_i64(s: String) -> Bool:
    if not _is_int(s):
        return False
    var b = s.as_bytes()
    var neg = b[0] == 45
    var start = 1 if (b[0] == 45 or b[0] == 43) else 0
    var digits = String(s[byte=start:])
    var i = 0
    while i + 1 < digits.byte_length() and digits.as_bytes()[i] == 48:
        i += 1
    var core = String(digits[byte=i:])
    if core.byte_length() < 19:
        return True
    if core.byte_length() > 19:
        return False
    var limit = "9223372036854775807" if not neg else "9223372036854775808"
    return core <= limit


def _is_float(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    if n == 0:
        return False
    var i = 0
    if b[0] == 45 or b[0] == 43:
        i = 1
    var digits_seen = False
    while i < n and b[i] >= 48 and b[i] <= 57:
        i += 1
        digits_seen = True
    if i < n and b[i] == 46:
        i += 1
        while i < n and b[i] >= 48 and b[i] <= 57:
            i += 1
            digits_seen = True
    if not digits_seen:
        return False
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 45 or b[i] == 43):
            i += 1
        var exp_digits = False
        while i < n and b[i] >= 48 and b[i] <= 57:
            i += 1
            exp_digits = True
        if not exp_digits:
            return False
    return i == n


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

    if _fits_i64(digits):
        return digits

    var has_dot = digits.find(".") >= 0
    var has_e = digits.find("e") >= 0
    if (has_dot or has_e) and _is_float(digits):
        if has_dot:
            return digits
        return digits + "_f64"

    if d.byte_length() == 0:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    var quote = String(d[byte=0:1])
    var n = d.byte_length()
    if n < 2 or String(d[byte = n - 1 :]) != quote:
        return None
    var inner = String(d[byte=1 : n - 1])
    if inner.find("\\") >= 0 or inner.find('"') >= 0 or inner.find("'") >= 0:
        return None
    return String('String::from("') + inner + String('")')
