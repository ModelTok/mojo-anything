from std.collections import Optional


def _is_int(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var start = 0
    if s.startswith("-") or s.startswith("+"):
        start = 1
    if start >= s.byte_length():
        return False
    for i in range(start, s.byte_length()):
        var c = s[byte=i]
        if c < "0" or c > "9":
            return False
    return True


def _is_float(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var i = 0
    if s[byte=0] == "-" or s[byte=0] == "+":
        i = 1
    var digits = 0
    while i < n and s[byte=i] >= "0" and s[byte=i] <= "9":
        i += 1
        digits += 1
    if i < n and s[byte=i] == ".":
        i += 1
        while i < n and s[byte=i] >= "0" and s[byte=i] <= "9":
            i += 1
            digits += 1
    if digits == 0:
        return False
    if i < n and (s[byte=i] == "e" or s[byte=i] == "E"):
        i += 1
        if i < n and (s[byte=i] == "-" or s[byte=i] == "+"):
            i += 1
        var exp_digits = 0
        while i < n and s[byte=i] >= "0" and s[byte=i] <= "9":
            i += 1
            exp_digits += 1
        if exp_digits == 0:
            return False
    return i == n


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return Optional[String]("true")
    if d == "False" or d == "false":
        return Optional[String]("false")
    if d == "None":
        return Optional[String]()
    var digits = String(d.replace("_", ""))
    if _is_int(digits):
        return Optional[String](digits)
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_float(digits):
        if digits.find(".") >= 0:
            return Optional[String](digits)
        return Optional[String](digits + "_f64")
    if d.byte_length() == 0:
        return Optional[String]()
    var quote = d[byte=0]
    if quote != "\"" and quote != "'":
        return Optional[String]()
    if d.byte_length() < 2 or d[byte=d.byte_length() - 1] != quote:
        return Optional[String]()
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return Optional[String]()
    return Optional[String]("String::from(\"" + inner + "\")")
