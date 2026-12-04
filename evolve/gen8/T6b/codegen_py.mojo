def rust_literal(default: String) -> Optional[String]:
    var d = default.strip()
    if d == "True" or d == "true":
        return Optional[String]("true")
    if d == "False" or d == "false":
        return Optional[String]("false")
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    var b = digits.as_bytes()
    var n = len(b)
    var s = 1 if n > 0 and (b[0] == 43 or b[0] == 45) else 0
    var neg = n > 0 and b[0] == 45
    var p = s
    while p < n and b[p] >= 48 and b[p] <= 57:
        p += 1
    var int_ok = p == n and p > s
    if int_ok:
        var z = s
        while z < n and b[z] == 48:
            z += 1
        var nd = n - z
        var limit = "9223372036854775808" if neg else "9223372036854775807"
        int_ok = nd < 19 or (nd == 19 and String(digits[byte=z:]) <= limit)
    if int_ok:
        return Optional[String](digits)
    if "." in digits or "e" in digits:
        var m = p - s
        if p < n and b[p] == 46:
            p += 1
            var st = p
            while p < n and b[p] >= 48 and b[p] <= 57:
                p += 1
            m += p - st
        var fok = m > 0
        if fok and p < n and (b[p] == 101 or b[p] == 69):
            p += 1
            if p < n and (b[p] == 43 or b[p] == 45):
                p += 1
            var st2 = p
            while p < n and b[p] >= 48 and b[p] <= 57:
                p += 1
            fok = p > st2
        fok = fok and p == n
        if fok:
            return Optional[String](digits if "." in digits else digits + "_f64")
    var m2 = d.byte_length()
    var db = d.as_bytes()
    if m2 < 2 or (db[0] != 34 and db[0] != 39) or db[m2 - 1] != db[0]:
        return None
    var inner = String(d[byte=1:m2 - 1])
    if "\\" in inner or "\"" in inner or "'" in inner:
        return None
    return Optional[String]("String::from(\"" + inner + "\")")
