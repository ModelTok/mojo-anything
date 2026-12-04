def _is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    var neg = False
    var c = s[0]
    if c == 43 or c == 45:
        neg = c == 45
        i = 1
    if i >= s.byte_length():
        return False
    var limit: Int = 9223372036854775807
    if neg:
        limit += 1
    var v: Int = 0
    while i < s.byte_length():
        c = s[i]
        if c < 48 or c > 57:
            return False
        var dv = c - 48
        if v > (limit - dv) // 10:
            return False
        v = v * 10 + dv
        i += 1
    return True


def _is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    var c = s[0]
    if c == 43 or c == 45:
        i = 1
    if i >= s.byte_length():
        return False
    var rest = String(s[byte=i:])
    var low = rest.lower()
    if low == "inf" or low == "infinity" or low == "nan":
        return True
    var seen = False
    while i < s.byte_length():
        c = s[i]
        if c < 48 or c > 57:
            break
        seen = True
        i += 1
    if i < s.byte_length() and s[i] == 46:
        i += 1
        while i < s.byte_length():
            c = s[i]
            if c < 48 or c > 57:
                break
            seen = True
            i += 1
    if not seen:
        return False
    if i < s.byte_length() and (s[i] == 101 or s[i] == 69):
        i += 1
        if i < s.byte_length() and (s[i] == 43 or s[i] == 45):
            i += 1
        if i >= s.byte_length():
            return False
        while i < s.byte_length():
            c = s[i]
            if c < 48 or c > 57:
                return False
            i += 1
    return i == s.byte_length()


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = d.replace("_", "")
    if _is_i64(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_f64(digits):
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"
    if d.byte_length() < 2:
        return None
    var q = d[0]
    if q != 34 and q != 39:
        return None
    if d[d.byte_length() - 1] != q:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
