def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None

    var digits = String()
    for c in d.codepoints():
        var s = String(c)
        if s != "_":
            digits += s

    if parses_i64(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and parses_f64(digits):
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"

    if d.byte_length() == 0:
        return None
    var quote = d.as_bytes()[0]
    if quote != 34 and quote != 39:
        return None
    if d.as_bytes()[d.byte_length() - 1] != quote:
        return None

    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"


def parses_i64(s: String) -> Bool:
    try:
        var n = atol(s)
        return n >= -9223372036854775808 and n <= 9223372036854775807
    except:
        return False


def parses_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    var digits_before = 0
    while i < s.byte_length() and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
        digits_before += 1
        i += 1
    var has_dot = False
    var digits_after = 0
    if i < s.byte_length() and s.as_bytes()[i] == 46:
        has_dot = True
        i += 1
        while i < s.byte_length() and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
            digits_after += 1
            i += 1
    if digits_before + digits_after == 0:
        return False
    if i < s.byte_length() and (s.as_bytes()[i] == 101 or s.as_bytes()[i] == 69):
        i += 1
        if i < s.byte_length() and (s.as_bytes()[i] == 43 or s.as_bytes()[i] == 45):
            i += 1
        var exponent_digits = 0
        while i < s.byte_length() and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
            exponent_digits += 1
            i += 1
        if exponent_digits == 0:
            return False
    return i == s.byte_length()
