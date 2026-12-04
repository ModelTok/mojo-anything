from memory import Optional, OptionalReg

def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits: String = ""
    for i in range(d.byte_length()):
        var c = String(d[byte=i:i + 1])
        if c != "_":
            digits += c
    if is_i64(digits):
        return digits
    if (digits.find(".") != -1 or digits.find("e") != -1) and is_f64(digits):
        if digits.find(".") != -1:
            return digits
        return digits + "_f64"
    if d.byte_length() < 2:
        return None
    var quote = String(d[byte=0:1])
    if quote != "\"" and quote != "'":
        return None
    if String(d[byte=d.byte_length() - 1:d.byte_length()]) != quote:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    return String("String::from(\"" + inner + "\")")

def is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    var negative = False
    if String(s[byte=0:1]) == "-" or String(s[byte=0:1]) == "+":
        i = 1
        negative = String(s[byte=0:1]) == "-"
    if i == s.byte_length():
        return False
    var value: UInt64 = 0
    var limit: UInt64 = 9223372036854775808 if negative else 9223372036854775807
    while i < s.byte_length():
        var c = String(s[byte=i:i + 1])
        if c < "0" or c > "9":
            return False
        var digit: UInt64 = UInt64(ord(c)) - 48
        if value > (limit - digit) // 10:
            return False
        value = value * 10 + digit
        i += 1
    return True

def is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if String(s[byte=i:i + 1]) == "-" or String(s[byte=i:i + 1]) == "+":
        i += 1
    var mantissa_digits = 0
    var exponent_digits = 0
    var dot = False
    var exponent = False
    var exponent_sign = False
    while i < s.byte_length():
        var c = String(s[byte=i:i + 1])
        if c >= "0" and c <= "9":
            if exponent:
                exponent_digits += 1
            else:
                mantissa_digits += 1
        elif c == "." and not dot and not exponent and mantissa_digits > 0:
            dot = True
        elif c == "e" and not exponent and mantissa_digits > 0:
            exponent = True
            if i + 1 < s.byte_length() and (String(s[byte=i + 1:i + 2]) == "-" or String(s[byte=i + 1:i + 2]) == "+"):
                exponent_sign = True
                i += 1
        else:
            return False
        i += 1
    if mantissa_digits == 0 or (exponent and exponent_digits == 0):
        return False
    return True
