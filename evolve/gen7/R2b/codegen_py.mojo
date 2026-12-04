from std.collections import Optional


def is_int_literal(s: String) -> Bool:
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


def is_int64_literal(s: String) -> Bool:
    if not is_int_literal(s):
        return False
    var b = s.as_bytes()
    var n = len(b)
    var neg = b[0] == 45
    var start = 1 if (b[0] == 45 or b[0] == 43) else 0
    var k = start
    while k < n - 1 and b[k] == 48:
        k += 1
    var ndigits = n - k
    if ndigits < 19:
        return True
    if ndigits > 19:
        return False
    var limit = "9223372036854775807"
    if neg:
        limit = "9223372036854775808"
    var lb = limit.as_bytes()
    var j = 0
    while j < 19:
        if b[k + j] < lb[j]:
            return True
        if b[k + j] > lb[j]:
            return False
        j += 1
    return True


def is_float_literal(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    var i = 0
    if n == 0:
        return False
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
        return Optional[String](String("true"))
    if d == "False" or d == "false":
        return Optional[String](String("false"))
    if d == "None":
        return Optional[String](None)
    var digits = String("")
    for c in d.codepoints():
        if String(c) != "_":
            digits += String(c)
    if is_int64_literal(digits):
        return Optional[String](digits)
    var has_dot = digits.find(".") >= 0
    var has_e = digits.find("e") >= 0
    if (has_dot or has_e) and is_float_literal(digits):
        if has_dot:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")
    var n = d.byte_length()
    if n < 2:
        return Optional[String](None)
    var db = d.as_bytes()
    var quote = db[0]
    if quote != 34 and quote != 39:
        return Optional[String](None)
    if db[n - 1] != quote:
        return Optional[String](None)
    var inner = String(d[byte=1:n - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return Optional[String](None)
    return Optional[String]("String::from(\"" + inner + "\")")
