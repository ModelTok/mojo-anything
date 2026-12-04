def _is_i64(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    var i = 0
    var limit: UInt64 = 9223372036854775807
    if n > 0 and (b[0] == 43 or b[0] == 45):
        if b[0] == 45:
            limit = 9223372036854775808
        i = 1
    if i >= n:
        return False
    var acc: UInt64 = 0
    while i < n:
        var c = b[i]
        if c < 48 or c > 57:
            return False
        var d = UInt64(c - 48)
        if acc > (limit - d) // 10:
            return False
        acc = acc * 10 + d
        i += 1
    return True


def _is_f64(s: String) -> Bool:
    var b = s.as_bytes()
    var n = len(b)
    var i = 0
    if i < n and (b[i] == 43 or b[i] == 45):
        i += 1
    var digits = 0
    while i < n and b[i] >= 48 and b[i] <= 57:
        digits += 1
        i += 1
    if i < n and b[i] == 46:
        i += 1
        while i < n and b[i] >= 48 and b[i] <= 57:
            digits += 1
            i += 1
    if digits == 0:
        return False
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 43 or b[i] == 45):
            i += 1
        var e = 0
        while i < n and b[i] >= 48 and b[i] <= 57:
            e += 1
            i += 1
        if e == 0:
            return False
    return i == n


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    if _is_i64(digits):
        return digits
    if ("." in digits or "e" in digits) and _is_f64(digits):
        if "." in digits:
            return digits
        return digits + "_f64"
    var n = d.byte_length()
    if n < 2:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    if d.as_bytes()[n - 1] != q:
        return None
    var inner = String(d[byte=1:n - 1])
    if "\\" in inner or "\"" in inner or "'" in inner:
        return None
    return "String::from(\"" + inner + "\")"
