from std.collections import Optional

def _is_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s[byte=0] == 43 or s[byte=0] == 45:
        i = 1
    if i >= s.byte_length():
        return False
    while i < s.byte_length():
        var c = s[byte=i]
        if c < 48 or c > 57:
            return False
        i += 1
    var n = Int64(0)
    try:
        n = Int64(s)
    except:
        return False
    return n >= -9223372036854775808 and n <= 9223372036854775807

def _is_f64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s[byte=0] == 43 or s[byte=0] == 45:
        i = 1
    var digits = 0
    while i < s.byte_length():
        var c = s[byte=i]
        if c >= 48 and c <= 57:
            digits += 1
            i += 1
        else:
            break
    if i < s.byte_length() and s[byte=i] == 46:
        i += 1
        while i < s.byte_length():
            var c = s[byte=i]
            if c >= 48 and c <= 57:
                digits += 1
                i += 1
            else:
                break
    if digits == 0:
        return False
    if i < s.byte_length() and (s[byte=i] == 101 or s[byte=i] == 69):
        i += 1
        if i < s.byte_length() and (s[byte=i] == 43 or s[byte=i] == 45):
            i += 1
        var ed = 0
        while i < s.byte_length():
            var c = s[byte=i]
            if c >= 48 and c <= 57:
                ed += 1
                i += 1
            else:
                break
        if ed == 0:
            return False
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
