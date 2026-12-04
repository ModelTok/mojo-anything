from std.collections import Optional


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return Optional[String]("true")
    if d == "False" or d == "false":
        return Optional[String]("false")
    if d == "None":
        return Optional[String]()

    var digits = String(d.replace("_", ""))
    var n = digits.byte_length()

    var is_int = n > 0
    var start = 0
    if is_int and (String(digits[byte=0:1]) == "-" or String(digits[byte=0:1]) == "+"):
        start = 1
    if start >= n:
        is_int = False
    for i in range(start, n):
        var c = String(digits[byte=i:i + 1])
        if not (c >= "0" and c <= "9"):
            is_int = False
            break
    if is_int:
        if n - start > 19:
            return Optional[String]()
        return Optional[String](digits)

    if digits.find(".") >= 0 or digits.find("e") >= 0 or digits.find("E") >= 0:
        var ok = True
        var seen_digit = False
        var seen_e = False
        var seen_dot = False
        for i in range(n):
            var c = String(digits[byte=i:i + 1])
            if c >= "0" and c <= "9":
                seen_digit = True
            elif c == "." and not seen_dot and not seen_e:
                seen_dot = True
            elif (c == "e" or c == "E") and seen_digit and not seen_e:
                seen_e = True
                seen_digit = False
            elif (c == "-" or c == "+") and (i == 0 or String(digits[byte=i - 1:i]) == "e" or String(digits[byte=i - 1:i]) == "E"):
                pass
            else:
                ok = False
                break
        if ok and seen_digit:
            if digits.find(".") >= 0:
                return Optional[String](digits)
            return Optional[String](digits + "_f64")

    if n == 0:
        return Optional[String]()
    var q = String(d[byte=0:1])
    if not (q == '"' or q == "'"):
        return Optional[String]()
    var dn = d.byte_length()
    if dn < 2 or String(d[byte=dn - 1:dn]) != q:
        return Optional[String]()
    var inner = String(d[byte=1:dn - 1])
    if inner.find("\\") >= 0 or inner.find('"') >= 0 or inner.find("'") >= 0:
        return Optional[String]()
    return Optional[String]('String::from("' + inner + '")')
