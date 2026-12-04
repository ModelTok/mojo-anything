def _is_i64(digits: String) -> Bool:
    var s = String(digits)
    var neg = False
    if s.startswith("+") or s.startswith("-"):
        neg = s.startswith("-")
        s = String(s[byte=1:])
    if s.byte_length() == 0:
        return False
    for c in s.codepoints():
        var ch = String(c)
        if ch < "0" or ch > "9":
            return False
    if not neg:
        if s.byte_length() > 19:
            return False
        if s.byte_length() == 19 and s > "9223372036854775807":
            return False
    else:
        if s.byte_length() > 19:
            return False
        if s.byte_length() == 19 and s > "9223372036854775808":
            return False
    return True


def _is_f64(digits: String) -> Bool:
    var s = String(digits)
    if s.byte_length() == 0:
        return False
    var i = 0
    var n = s.byte_length()
    if s.as_bytes()[i] == 43 or s.as_bytes()[i] == 45:
        i += 1
    var has_digit = False
    while i < n and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
        i += 1
        has_digit = True
    if i < n and s.as_bytes()[i] == 46:
        i += 1
        while i < n and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
            i += 1
            has_digit = True
    if not has_digit:
        return False
    if i < n and (s.as_bytes()[i] == 101 or s.as_bytes()[i] == 69):
        i += 1
        if i < n and (s.as_bytes()[i] == 43 or s.as_bytes()[i] == 45):
            i += 1
        var exp_digit = False
        while i < n and s.as_bytes()[i] >= 48 and s.as_bytes()[i] <= 57:
            i += 1
            exp_digit = True
        if not exp_digit:
            return False
    if i != n:
        return False
    var low = s.lower()
    if low == "inf" or low == "infinity" or low == "nan":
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
    if _is_i64(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_f64(digits):
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var quote = String(d[byte=0:1])
    if quote != "\"" and quote != "'":
        return None
    if d.byte_length() < 2:
        return None
    if String(d[byte = d.byte_length() - 1 :]) != quote:
        return None
    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
