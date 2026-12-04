from std.collections import Optional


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
    var n = d.byte_length()
    if n < 2 or d.as_bytes()[n - 1] != quote:
        return None
    var inner = String(d[byte = 1 : n - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"


def _is_i64(s: String) -> Bool:
    var b = s.as_bytes()
    var n = s.byte_length()
    if n == 0:
        return False
    var i = 0
    if b[0] == 43 or b[0] == 45:
        i = 1
        if n == 1:
            return False
    while i < n:
        if b[i] < 48 or b[i] > 57:
            return False
        i += 1
    var digits_only = s
    if b[0] == 43 or b[0] == 45:
        digits_only = String(s[byte=1:])
    var m = digits_only.byte_length()
    if m > 19:
        return False
    if m == 19:
        if digits_only.as_bytes()[0] >= 57:
            return False
        if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
            pass
    return True


def _is_f64(s: String) -> Bool:
    var b = s.as_bytes()
    var n = s.byte_length()
    if n == 0:
        return False
    var i = 0
    if b[0] == 43 or b[0] == 45:
        i = 1
    var seen_digit = False
    while i < n and b[i] >= 48 and b[i] <= 57:
        seen_digit = True
        i += 1
    if i < n and b[i] == 46:
        i += 1
        while i < n and b[i] >= 48 and b[i] <= 57:
            seen_digit = True
            i += 1
    if not seen_digit:
        return False
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 43 or b[i] == 45):
            i += 1
        var exp_digit = False
        while i < n and b[i] >= 48 and b[i] <= 57:
            exp_digit = True
            i += 1
        if not exp_digit:
            return False
    return i == n
