from std.collections import Optional


def _is_int(s: String) -> Bool:
    var b = s.as_bytes()
    var n = b.__len__()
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
    var start = 1 if (b[0] == 45 or b[0] == 43) else 0
    var first_nonzero = start
    while first_nonzero < n and b[first_nonzero] == 48:
        first_nonzero += 1
    var sig = n - first_nonzero
    if sig == 0:
        return True
    if sig > 19:
        return False
    if sig < 19:
        return True
    var lim = "9223372036854775807" if b[0] != 45 else "9223372036854775808"
    var lb = lim.as_bytes()
    var j = 0
    while j < 19:
        var c = b[first_nonzero + j]
        if c < lb[j]:
            return True
        if c > lb[j]:
            return False
        j += 1
    return True


def _is_float(s: String) -> Bool:
    var b = s.as_bytes()
    var n = b.__len__()
    if n == 0:
        return False
    var i = 0
    if b[0] == 45 or b[0] == 43:
        i = 1
    var digits_before = 0
    while i < n and b[i] >= 48 and b[i] <= 57:
        digits_before += 1
        i += 1
    var digits_after = 0
    if i < n and b[i] == 46:
        i += 1
        while i < n and b[i] >= 48 and b[i] <= 57:
            digits_after += 1
            i += 1
    if digits_before == 0 and digits_after == 0:
        return False
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 45 or b[i] == 43):
            i += 1
        var exp_digits = 0
        while i < n and b[i] >= 48 and b[i] <= 57:
            exp_digits += 1
            i += 1
        if exp_digits == 0:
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
    if _is_int(digits):
        return Optional[String](digits)
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_float(digits):
        if digits.find(".") >= 0:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")
    var b = d.as_bytes()
    if b.__len__() == 0:
        return None
    var quote = b[0]
    if quote != 34 and quote != 39:
        return None
    if b.__len__() < 2 or b[b.__len__() - 1] != quote:
        return None
    var inner = String(d[byte=1:b.__len__() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return Optional[String]("String::from(\"" + inner + "\")")
