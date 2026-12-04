def _is_int(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    var i = 0
    if n > 0 and (b[0] == 43 or b[0] == 45):
        i = 1
    if i >= n:
        return False
    for j in range(i, n):
        if b[j] < 48 or b[j] > 57:
            return False
    try:
        _ = Int(s)
        return True
    except:
        return False

def _is_float(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    var i = 0
    if n > 0 and (b[0] == 43 or b[0] == 45):
        i = 1
    var rest = String(s[byte=i:]).lower()
    if rest == "inf" or rest == "infinity" or rest == "nan":
        return True
    var digits = 0
    var seen_dot = False
    while i < n:
        var c = b[i]
        if c >= 48 and c <= 57:
            digits += 1
        elif c == 46 and not seen_dot:
            seen_dot = True
        else:
            break
        i += 1
    if digits == 0:
        return False
    if i == n:
        return True
    if b[i] != 101 and b[i] != 69:
        return False
    i += 1
    if i < n and (b[i] == 43 or b[i] == 45):
        i += 1
    if i >= n:
        return False
    while i < n:
        if b[i] < 48 or b[i] > 57:
            return False
        i += 1
    return True

def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits = d.replace("_", "")
    if _is_int(digits):
        return digits
    var dot = "." in digits
    if (dot or "e" in digits) and _is_float(digits):
        if dot:
            return digits
        return digits + "_f64"
    var n = d.byte_length()
    if n < 2:
        return None
    var q = d.as_bytes()[0]
    if (q != 34 and q != 39) or d.as_bytes()[n - 1] != q:
        return None
    var inner = String(d[byte=1:n - 1])
    if "\\" in inner or '"' in inner or "'" in inner:
        return None
    return String('String::from("') + inner + '")'
