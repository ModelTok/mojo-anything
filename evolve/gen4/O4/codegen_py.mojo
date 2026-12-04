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
        _ = atol(s)
    except:
        return False
    return True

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
    var dot = False
    while i < n and ((b[i] >= 48 and b[i] <= 57) or (b[i] == 46 and not dot)):
        if b[i] == 46:
            dot = True
        else:
            digits += 1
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
    var dot = digits.find(".") >= 0
    if (dot or digits.find("e") >= 0) and _is_float(digits):
        if dot:
            return digits
        return digits + "_f64"
    if d.byte_length() < 2:
        return None
    var q = String(d[byte=0:1])
    if q != '"' and q != "'":
        return None
    if not d.endswith(q):
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find('"') >= 0 or inner.find("'") >= 0:
        return None
    return 'String::from("' + inner + '")'
