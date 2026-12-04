def _is_i64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var start = 0
    var neg = False
    if s[0] == 45:
        neg = True
        start = 1
    elif s[0] == 43:
        start = 1
    var digits = n - start
    if digits == 0:
        return False
    for i in range(start, n):
        if s[i] < 48 or s[i] > 57:
            return False
    if digits < 19:
        return True
    if digits > 19:
        return False
    var lim = "9223372036854775808" if neg else "9223372036854775807"
    for i in range(digits):
        var b = s[start + i]
        var lb = lim[i]
        if b < lb:
            return True
        if b > lb:
            return False
    return True

def _is_f64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var i = 0
    if s[0] == 43 or s[0] == 45:
        i = 1
    var before = 0
    while i < n and s[i] >= 48 and s[i] <= 57:
        i += 1
        before += 1
    var after = 0
    if i < n and s[i] == 46:
        i += 1
        while i < n and s[i] >= 48 and s[i] <= 57:
            i += 1
            after += 1
    if before == 0 and after == 0:
        return False
    if i < n:
        if s[i] != 101:
            return False
        i += 1
        if i < n and (s[i] == 43 or s[i] == 45):
            i += 1
        if i >= n:
            return False
        while i < n:
            if s[i] < 48 or s[i] > 57:
                return False
            i += 1
    return i == n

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
    if digits.find(".") >= 0 or digits.find("e") >= 0:
        if _is_f64(digits):
            if digits.find(".") >= 0:
                return digits
            return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var q = d[0]
    if q != 34 and q != 39:
        return None
    if d.byte_length() < 2:
        return None
    var inner = String(d[byte=1:byte=d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
