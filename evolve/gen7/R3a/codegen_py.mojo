from std.collections import Optional


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return Optional[String]("true")
    if d == "False" or d == "false":
        return Optional[String]("false")
    if d == "None":
        return Optional[String]()

    var digits = String("")
    for c in d.codepoint_slices():
        if c != "_":
            digits += String(c)

    if _is_i64(digits):
        return Optional[String](digits)
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_f64(digits):
        if digits.find(".") >= 0:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")

    if d.byte_length() < 2:
        return Optional[String]()
    var quote = String(d[byte=0:1])
    if quote != "\"" and quote != "'":
        return Optional[String]()
    if not d.endswith(quote):
        return Optional[String]()
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return Optional[String]()
    return Optional[String]("String::from(\"" + inner + "\")")


def _is_i64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var start = 0
    if String(s[byte=0:1]) == "+" or String(s[byte=0:1]) == "-":
        start = 1
    if start == n:
        return False
    for i in range(start, n):
        var b = s.as_bytes()[i]
        if b < 48 or b > 57:
            return False
    return True


def _is_f64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var seen_digit = False
    var seen_dot = False
    var seen_exp = False
    var i = 0
    if String(s[byte=0:1]) == "+" or String(s[byte=0:1]) == "-":
        i = 1
    while i < n:
        var ch = String(s[byte=i:i + 1])
        var b = s.as_bytes()[i]
        if b >= 48 and b <= 57:
            seen_digit = True
        elif ch == ".":
            if seen_dot or seen_exp:
                return False
            seen_dot = True
        elif ch == "e" or ch == "E":
            if seen_exp or not seen_digit:
                return False
            seen_exp = True
            if i + 1 < n and (String(s[byte=i + 1:i + 2]) == "+" or String(s[byte=i + 1:i + 2]) == "-"):
                i += 1
            if i + 1 >= n:
                return False
        else:
            return False
        i += 1
    return seen_digit
