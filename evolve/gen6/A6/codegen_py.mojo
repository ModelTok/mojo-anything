from std.math import sqrt


def is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    if i == s.byte_length():
        return False
    for j in range(i, s.byte_length()):
        var b = s.as_bytes()[j]
        if b < 48 or b > 57:
            return False
    try:
        var v = atol(s)
        return v >= -9223372036854775808 and v <= 9223372036854775807
    except:
        return False


def is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    if s == "inf" or s == "-inf" or s == "+inf" or s == "NaN" or s == "nan" or s == "-NaN" or s == "+NaN" or s == "-nan" or s == "+nan" or s == "Infinity" or s == "-Infinity" or s == "+Infinity" or s == "infinity" or s == "-infinity" or s == "+infinity":
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    var decimal = 0
    var digit = 0
    var exponent = 0
    for j in range(i, s.byte_length()):
        var b = s.as_bytes()[j]
        if b == 46:
            decimal += 1
            if decimal > 1 or exponent > 0:
                return False
        elif b == 101 or b == 69:
            exponent += 1
            if exponent > 1 or digit == 0:
                return False
            if j == s.byte_length() - 1:
                return False
            var k = j + 1
            if s.as_bytes()[k] == 43 or s.as_bytes()[k] == 45:
                k += 1
            if k == s.byte_length():
                return False
            for m in range(k, s.byte_length()):
                var c = s.as_bytes()[m]
                if c < 48 or c > 57:
                    return False
            break
        elif b >= 48 and b <= 57:
            digit += 1
        else:
            return False
        if exponent == 1 and j > i and (s.as_bytes()[j - 1] == 101 or s.as_bytes()[j - 1] == 69):
            digit = 0
    if exponent == 1:
        var e = s.find("e")
        if e < 0:
            e = s.find("E")
        var k = e + 1
        if s.as_bytes()[k] == 43 or s.as_bytes()[k] == 45:
            k += 1
        for m in range(k, s.byte_length()):
            var c = s.as_bytes()[m]
            if c < 48 or c > 57:
                return False
        return True
    return digit > 0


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
    if is_i64(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and is_f64(digits):
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var first = String(d[byte=0:1])
    if first != "\"" and first != "'":
        return None
    if d.byte_length() < 2 or String(d[byte=d.byte_length() - 1:]) != first:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
