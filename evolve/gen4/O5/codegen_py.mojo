from std.collections import Optional


def _is_int(digits: String) -> Bool:
    var n = digits.byte_length()
    if n == 0:
        return False
    var k = 0
    if digits[byte=0] == "+" or digits[byte=0] == "-":
        k = 1
    if n == k:
        return False
    for i in range(k, n):
        var ch = digits[byte=i]
        if ch < "0" or ch > "9":
            return False
    return True


def _is_float(digits: String) -> Bool:
    var n = digits.byte_length()
    if n == 0:
        return False
    var j = 0
    if digits[byte=0] == "+" or digits[byte=0] == "-":
        j = 1
    var seen_digit = False
    var seen_e = False
    var seen_dot = False
    var i = j
    while i < n:
        var ch = digits[byte=i]
        if ch >= "0" and ch <= "9":
            seen_digit = True
        elif ch == "." and not seen_dot and not seen_e:
            seen_dot = True
        elif (ch == "e" or ch == "E") and seen_digit and not seen_e:
            seen_e = True
            seen_digit = False
        elif (ch == "+" or ch == "-") and seen_e and i > 0 and (digits[byte=i - 1] == "e" or digits[byte=i - 1] == "E"):
            pass
        else:
            return False
        i += 1
    return seen_digit


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return Optional[String](String("true"))
    if d == "False" or d == "false":
        return Optional[String](String("false"))
    if d == "None":
        return Optional[String]()
    var digits = String("")
    for c in d.codepoint_slices():
        if c != "_":
            digits += String(c)
    if _is_int(digits):
        return Optional[String](digits)
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_float(digits):
        if digits.find(".") >= 0:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")
    if d.byte_length() < 2:
        return Optional[String]()
    var q = d[byte=0]
    if (q != "\"" and q != "'") or d[byte=d.byte_length() - 1] != q:
        return Optional[String]()
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return Optional[String]()
    return Optional[String](String("String::from(\"") + inner + "\")")
