def _parse_i64(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    var b = s.as_bytes()
    if b[0] == 43 or b[0] == 45:
        i = 1
        if s.byte_length() == 1:
            return False
    if i < s.byte_length() and b[i] == 48 and s.byte_length() - i > 1:
        return False
    var neg = b[0] == 45
    var acc: Int = 0
    for j in range(i, s.byte_length()):
        var c = b[j]
        if c < 48 or c > 57:
            return False
        var d = Int(c) - 48
        if neg:
            if acc < -922337203685477580 or (acc == -922337203685477580 and d > 8):
                return False
            acc = acc * 10 - d
        else:
            if acc > 922337203685477580 or (acc == 922337203685477580 and d > 7):
                return False
            acc = acc * 10 + d
    return True


def _parse_f64(s: String) -> Bool:
    var t = String(s.strip())
    var n = t.byte_length()
    if n == 0:
        return False
    var b = t.as_bytes()
    var i = 0
    if b[0] == 43 or b[0] == 45:
        i = 1
    var lower = String(t.lower())
    var lb = lower.as_bytes()
    if i < n and lb[i] == 105:
        if i + 3 == n and lb[i] == 105 and lb[i + 1] == 110 and lb[i + 2] == 102:
            return True
        if i + 8 == n and String(lower[byte=i:n]) == "infinity":
            return True
        return False
    if i < n and lb[i] == 110:
        if i + 3 == n and lb[i] == 110 and lb[i + 1] == 97 and lb[i + 2] == 110:
            return True
        return False
    var digits = 0
    while i < n and b[i] >= 48 and b[i] <= 57:
        i += 1
        digits += 1
    if i < n and b[i] == 46:
        i += 1
        while i < n and b[i] >= 48 and b[i] <= 57:
            i += 1
            digits += 1
    if digits == 0:
        return False
    if i < n and (b[i] == 101 or b[i] == 69):
        i += 1
        if i < n and (b[i] == 43 or b[i] == 45):
            i += 1
        var ed = 0
        while i < n and b[i] >= 48 and b[i] <= 57:
            i += 1
            ed += 1
        if ed == 0:
            return False
    return i == n


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    if _parse_i64(digits):
        return digits
    if (digits.find(".") != -1 or digits.find("e") != -1) and _parse_f64(digits):
        if digits.find(".") != -1:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    if d.byte_length() < 2:
        return None
    if d.as_bytes()[d.byte_length() - 1] != q:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    return "String::from(\"" + inner + "\")"
