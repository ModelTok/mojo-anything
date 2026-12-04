from std.regex import Regex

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
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_f64(digits):
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var q = String(d[byte=0:1])
    if q != "\"" and q != "'":
        return None
    if d.byte_length() < 2:
        return None
    if String(d[byte = d.byte_length() - 1 :]) != q:
        return None
    var inner = String(d[byte = 1 : d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"

def _is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s[byte=0] == "+" or s[byte=0] == "-":
        i = 1
    if i >= s.byte_length():
        return False
    for j in range(i, s.byte_length()):
        var c = s[byte=j]
        if c < "0" or c > "9":
            return False
    try:
        _ = atol(s)
        return True
    except:
        return False

def _is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s[byte=0] == "+" or s[byte=0] == "-":
        i = 1
    if i >= s.byte_length():
        return False
    var has_digit = False
    var has_dot = False
    var has_e = False
    var e_pos = -1
    for j in range(i, s.byte_length()):
        var c = s[byte=j]
        if c >= "0" and c <= "9":
            has_digit = True
        elif c == ".":
            if has_dot or has_e:
                return False
            has_dot = True
        elif c == "e" or c == "E":
            if has_e or not has_digit:
                return False
            has_e = True
            e_pos = j
        elif c == "+" or c == "-":
            if j != e_pos + 1:
                return False
        else:
            return False
    if not has_digit:
        return False
    if has_e:
        if e_pos == s.byte_length() - 1:
            return False
        var after = String(s[byte = e_pos + 1 :])
        if after == "+" or after == "-":
            return False
    try:
        _ = atof(s)
        return True
    except:
        return False
