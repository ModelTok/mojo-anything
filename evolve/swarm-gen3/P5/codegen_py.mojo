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
    if (digits.find(".") != -1 or digits.find("e") != -1) and _is_f64(digits):
        if digits.find(".") != -1:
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
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find('"') != -1 or inner.find("'") != -1:
        return None
    return 'String::from("' + inner + '")'


def _is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 45 or s.as_bytes()[0] == 43:
        if s.byte_length() == 1:
            return False
        i = 1
    while i < s.byte_length():
        var c = s.as_bytes()[i]
        if c < 48 or c > 57:
            return False
        i += 1
    return True


def _is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 45 or s.as_bytes()[0] == 43:
        if s.byte_length() == 1:
            return False
        i = 1
    var digits = 0
    var dots = 0
    var exps = 0
    while i < s.byte_length():
        var c = s.as_bytes()[i]
        if c >= 48 and c <= 57:
            digits += 1
        elif c == 46:
            dots += 1
            if dots > 1:
                return False
        elif c == 101 or c == 69:
            exps += 1
            if exps > 1:
                return False
            if i + 1 < s.byte_length():
                var n = s.as_bytes()[i + 1]
                if n == 45 or n == 43:
                    i += 1
        else:
            return False
        i += 1
    return digits > 0
