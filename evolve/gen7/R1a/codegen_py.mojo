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
    var d = String(digits[byte=i:])
    var limit = "9223372036854775808" if neg else "9223372036854775807"
    if d.byte_length() != limit.byte_length():
        return d.byte_length() < limit.byte_length()
    return d <= limit


def _is_float(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    if n == 0:
        return False
    var lower = s.lower()
    if lower == "inf" or lower == "+inf" or lower == "-inf" or lower == "infinity" or lower == "+infinity" or lower == "-infinity" or lower == "nan" or lower == "+nan" or lower == "-nan":
        return True
    var i = 0
    if b[i] == 43 or b[i] == 45:
        i += 1
    var digits = 0
    while i < n and b[i] >= 48 and b[i] <= 57:
        i += 1
        digits += 1
    if i < n and b[i] == 46:
        i += 1
        while i < n and b[i] >= 48 and b[i] <= 57:
            i += 1
            digits += 1
    if digits == 0:
        return False
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 43 or b[i] == 45):
            i += 1
        var ed = 0
        while i < n and b[i] >= 48 and b[i] <= 57:
            i += 1
            ed += 1
        if ed == 0:
            return False
    return i == n


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return Optional[String]("true")
    if d == "False" or d == "false":
        return Optional[String]("false")
    if d == "None":
        return None
    var digits = d.replace("_", "")
    if _fits_i64(digits):
        return Optional[String](digits)
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_float(digits):
        if digits.find(".") >= 0:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")
    if d.byte_length() < 2:
        return None
    var quote = d.as_bytes()[0]
    if quote != 34 and quote != 39:
        return None
    var last = d.as_bytes()[d.byte_length() - 1]
    if last != quote:
        return None
    var inner = String(d[byte=1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return Optional[String]("String::from(\"" + inner + "\")")
