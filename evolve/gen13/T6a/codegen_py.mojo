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
        if c != "_":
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
    if d.byte_length() < 2:
        return None
    if d.as_bytes()[d.byte_length() - 1] != quote:
        return None
    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return 'String::from("' + inner + '")'


def _is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var b = s.as_bytes()
    var i = 0
    if b[0] == 43 or b[0] == 45:
        i = 1
        if s.byte_length() == 1:
            return False
    for j in range(i, s.byte_length()):
        if b[j] < 48 or b[j] > 57:
            return False
    try:
        var v = atol(s)
        if v < -9223372036854775808 or v > 9223372036854775807:
            return False
    except:
        return False
    return True


def _is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var b = s.as_bytes()
    var i = 0
    if b[0] == 43 or b[0] == 45:
        i = 1
    if i >= s.byte_length():
        return False
    var low = String(s[byte=i:]).lower()
    if low == "inf" or low == "infinity" or low == "nan":
        return True
    var seen_digit = False
    var seen_dot = False
    var seen_e = False
    var j = i
    while j < s.byte_length():
        var c = b[j]
        if c >= 48 and c <= 57:
            seen_digit = True
        elif c == 46:
            if seen_dot or seen_e:
                return False
            seen_dot = True
        elif c == 101 or c == 69:
            if seen_e or not seen_digit:
                return False
            seen_e = True
            if j + 1 < s.byte_length() and (b[j + 1] == 43 or b[j + 1] == 45):
                j += 1
            if j + 1 >= s.byte_length():
                return False
        else:
            return False
        j += 1
    return seen_digit
