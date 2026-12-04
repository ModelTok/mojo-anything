def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = ""
    for c in d.codepoints():
        if String(c) != "_":
            digits += String(c)
    if valid_i64(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and valid_f64(digits):
        return digits if digits.find(".") >= 0 else digits + "_f64"
    if d.byte_length() < 2:
        return None
    var q = String(d[byte=0:1])
    if q != "\"" and q != "'":
        return None
    if String(d[byte=d.byte_length() - 1:d.byte_length()]) != q:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
def valid_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    if i == s.byte_length():
        return False
    var n: UInt64 = 0
    var neg = s.as_bytes()[0] == 45
    var limit: UInt64 = UInt64(1) << 63 if neg else UInt64(9223372036854775807)
    while i < s.byte_length():
        var b = s.as_bytes()[i]
        if b < 48 or b > 57:
            return False
        var digit: UInt64 = UInt64(b - 48)
        if n > (limit - digit) // 10:
            return False
        n = n * 10 + digit
        i += 1
    return True
def valid_f64(s: String) -> Bool:
    if s.byte_length() == 0 or s == "inf" or s == "-inf" or s == "+inf" or s == "NaN" or s == "nan" or s == "infinity" or s == "-infinity" or s == "+infinity":
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    var digits = 0
    var dot = False
    var exp = False
    var exp_digits = 0
    while i < s.byte_length():
        var b = s.as_bytes()[i]
        if b >= 48 and b <= 57:
            digits += 1
            if exp:
                exp_digits += 1
        elif b == 46 and not dot and not exp:
            dot = True
        elif (b == 101 or b == 69) and not exp and digits > 0:
            exp = True
            if i + 1 < s.byte_length() and (s.as_bytes()[i + 1] == 43 or s.as_bytes()[i + 1] == 45):
                i += 1
        else:
            return False
        i += 1
    return digits > 0 and (not exp or exp_digits > 0)
