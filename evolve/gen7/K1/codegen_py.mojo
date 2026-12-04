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
    var b = s.as_bytes()
    var n = len(b)
    var neg = n > 0 and b[0] == 45
    var start = 1 if (n > 0 and (b[0] == 45 or b[0] == 43)) else 0
    var digits = String(s[byte=start:])
    var limit = "9223372036854775808" if neg else "9223372036854775807"
    var db = digits.byte_length()
    if db == 0 or db > limit.byte_length():
        return False
    if db < limit.byte_length():
        return True
    return digits <= limit


def _is_float(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    var i = 0
    if i < n and (b[i] == 45 or b[i] == 43):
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
        var lower = s.lower()
        var rest = String(lower[byte = (1 if (n > 0 and (b[0] == 45 or b[0] == 43)) else 0) :])
        return rest == "inf" or rest == "infinity" or rest == "nan"
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 45 or b[i] == 43):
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

    var digits = String()
    for c in d.codepoints():
        if String(c) != "_":
            digits += String(c)

    if _is_int(digits) and _fits_i64(digits):
        return Optional[String](digits)
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_float(digits):
        if digits.find(".") >= 0:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")

    var nb = d.byte_length()
    if nb < 2:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    if d.as_bytes()[nb - 1] != q:
        return None
    var inner = String(d[byte = 1 : nb - 1])
    if inner.find("\\") >= 0 or inner.find('"') >= 0 or inner.find("'") >= 0:
        return None
    return Optional[String]('String::from("' + inner + '")')
