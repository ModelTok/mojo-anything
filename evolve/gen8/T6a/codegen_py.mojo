from std.collections import Optional

def rust_literal(default: String) -> Optional[String]:
    var d = default.strip()
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits = d.replace("_", "")
    var b = digits.as_bytes()
    var n = len(b)
    var start = 0
    var neg = False
    if n > 0 and (b[0] == 43 or b[0] == 45):
        neg = b[0] == 45
        start = 1
    var ok_int = n > start
    var limit = UInt64(9223372036854775808) if neg else UInt64(9223372036854775807)
    var mag = UInt64(0)
    for i in range(start, n):
        var c = Int(b[i]) - 48
        if c < 0 or c > 9 or mag > (limit - UInt64(c)) // 10:
            ok_int = False
            break
        mag = mag * 10 + UInt64(c)
    if ok_int:
        return digits
    if "." in digits or "e" in digits:
        var j = start
        var mant = 0
        while j < n and b[j] >= 48 and b[j] <= 57:
            j += 1
            mant += 1
        if j < n and b[j] == 46:
            j += 1
            while j < n and b[j] >= 48 and b[j] <= 57:
                j += 1
                mant += 1
        var ok_f = mant > 0
        if ok_f and j < n and b[j] == 101:
            j += 1
            if j < n and (b[j] == 43 or b[j] == 45):
                j += 1
            var ed = 0
            while j < n and b[j] >= 48 and b[j] <= 57:
                j += 1
                ed += 1
            ok_f = ed > 0
        if ok_f and j == n:
            return digits if "." in digits else digits + "_f64"
    var q = d.as_bytes()
    var m = d.byte_length()
    if m < 2 or (q[0] != 34 and q[0] != 39) or q[m - 1] != q[0]:
        return None
    var inner = String(d[byte=1:m - 1])
    if "\\" in inner or "\"" in inner or "'" in inner:
        return None
    return "String::from(\"" + inner + "\")"
