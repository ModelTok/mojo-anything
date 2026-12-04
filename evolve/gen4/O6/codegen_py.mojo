from std.collections import Optional


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    var is_int = True
    var i = 0
    if digits.byte_length() > 0 and (digits[byte=0] == "+" or digits[byte=0] == "-"):
        i = 1
    if i >= digits.byte_length():
        is_int = False
    while i < digits.byte_length():
        var c = digits[byte=i]
        if c < "0" or c > "9":
            is_int = False
            break
        i += 1
    if is_int:
        var v = Int64(0)
        var overflow = False
        var k = 0
        if digits[byte=0] == "+" or digits[byte=0] == "-":
            k = 1
        while k < digits.byte_length():
            var digit = Int64(Int(digits[byte=k]) - Int("0"[byte=0]))
            if v > (9223372036854775807 - digit) // 10:
                overflow = True
                break
            v = v * 10 + digit
            k += 1
        if not overflow:
            return digits
    var has_dot = digits.find(".") != -1
    var has_e = digits.find("e") != -1
    if has_dot or has_e:
        var is_float = True
        var j = 0
        if digits.byte_length() > 0 and (digits[byte=0] == "+" or digits[byte=0] == "-"):
            j = 1
        var seen_digit = False
        var seen_dot = False
        var seen_e = False
        while j < digits.byte_length():
            var c = digits[byte=j]
            if c >= "0" and c <= "9":
                seen_digit = True
            elif c == "." and not seen_dot and not seen_e:
                seen_dot = True
            elif (c == "e" or c == "E") and not seen_e and seen_digit:
                seen_e = True
                seen_digit = False
                if j + 1 < digits.byte_length() and (digits[byte=j + 1] == "+" or digits[byte=j + 1] == "-"):
                    j += 1
            else:
                is_float = False
                break
            j += 1
        if is_float and seen_digit:
            if has_dot:
                return digits
            return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var quote = String(d[byte=0])
    if quote != "\"" and quote != "'":
        return None
    if d.byte_length() < 2 or d[byte=d.byte_length() - 1] != quote[byte=0]:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    return "String::from(\"" + inner + "\")"
