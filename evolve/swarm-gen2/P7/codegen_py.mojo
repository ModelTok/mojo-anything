from std.collections import Optional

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
    if (digits.find(".") != -1 or digits.find("e") != -1) and _is_f64(digits):
        if digits.find(".") != -1:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var quote = String(d[byte=0:1])
    if quote != "\"" and quote != "'":
        return None
    if d.byte_length() < 2:
        return None
    if String(d[byte=d.byte_length() - 1:]) != quote:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    return "String::from(\"" + inner + "\")"

def _is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if String(s[byte=0:1]) == "+" or String(s[byte=0:1]) == "-":
        i = 1
    if i >= s.byte_length():
        return False
    while i < s.byte_length():
        var c = String(s[byte=i:i + 1])
        if c < "0" or c > "9":
            return False
        i += 1
    return True

def _is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if String(s[byte=0:1]) == "+" or String(s[byte=0:1]) == "-":
        i = 1
    var digits = 0
    while i < s.byte_length():
        var c = String(s[byte=i:i + 1])
        if c >= "0" and c <= "9":
            digits += 1
            i += 1
        else:
            break
    if i < s.byte_length() and String(s[byte=i:i + 1]) == ".":
        i += 1
        while i < s.byte_length():
            var c = String(s[byte=i:i + 1])
            if c >= "0" and c <= "9":
                digits += 1
                i += 1
            else:
                break
    if digits == 0:
        return False
    if i < s.byte_length() and (String(s[byte=i:i + 1]) == "e" or String(s[byte=i:i + 1]) == "E"):
        i += 1
        if i < s.byte_length() and (String(s[byte=i:i + 1]) == "+" or String(s[byte=i:i + 1]) == "-"):
            i += 1
        var edigits = 0
        while i < s.byte_length():
            var c = String(s[byte=i:i + 1])
            if c >= "0" and c <= "9":
                edigits += 1
                i += 1
            else:
                break
        if edigits == 0:
            return False
    return i == s.byte_length()
