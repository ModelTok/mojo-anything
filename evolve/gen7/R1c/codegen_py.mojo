from std.collections import Optional


def _strip_underscores(s: String) -> String:
    var out = String()
    for c in s.codepoints():
        if c != Codepoint.ord("_"):
            out += String(c)
    return out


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
    for j in range(i, n):
        if b[j] < 48 or b[j] > 57:
            return False
    var digits = String(s[byte=i:n])
    var limit = "9223372036854775807"
    if b[0] == 45:
        limit = "9223372036854775808"
    var m = digits.byte_length()
    if m > 19:
        return False
    if m < 19:
        return True
    var lb = limit.as_bytes()
    var db = digits.as_bytes()
    for k in range(19):
        if db[k] < lb[k]:
            return True
        if db[k] > lb[k]:
            return False
    return True


def _is_float(s: String) -> Bool:
    var b = s.as_bytes()
    var n = b.__len__()
    if n == 0:
        return False
    var i = 0
    if b[0] == 45 or b[0] == 43:
        i = 1
    var digits = 0
    var dots = 0
    var exps = 0
    var j = i
    while j < n:
        var c = b[j]
        if c >= 48 and c <= 57:
            digits += 1
        elif c == 46:
            dots += 1
            if dots > 1 or exps > 0:
                return False
        elif c == 101 or c == 69:
            if exps > 0 or digits == 0:
                return False
            exps += 1
            digits = 0
            if j + 1 < n and (b[j + 1] == 45 or b[j + 1] == 43):
                j += 1
                if j + 1 >= n:
                    return False
        else:
            return False
        j += 1
    if exps > 0:
        return digits > 0
    return digits > 0 and (dots == 0 or dots == 1)


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return Optional[String]("true")
    if d == "False" or d == "false":
        return Optional[String]("false")
    if d == "None":
        return None

    var digits = _strip_underscores(d)
    if _is_int(digits):
        return Optional[String](digits)
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_float(digits):
        if digits.find(".") >= 0:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")

    var b = d.as_bytes()
    var n = b.__len__()
    if n < 2:
        return None
    var q = b[0]
    if q != 34 and q != 39:
        return None
    if b[n - 1] != q:
        return None
    var inner = String(d[byte=1 : n - 1])
    if inner.find("\\") >= 0 or inner.find('"') >= 0 or inner.find("'") >= 0:
        return None
    return Optional[String]('String::from("' + inner + '")')
