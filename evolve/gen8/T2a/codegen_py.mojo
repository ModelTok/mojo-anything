def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits = d.replace("_", "")
    var b = digits.as_bytes()
    var n = len(b)
    var i = 0
    if n > 0 and (b[0] == 43 or b[0] == 45):
        i = 1
    var j = i
    while j < n and b[j] >= 48 and b[j] <= 57:
        j += 1
    if j == n and j > i:
        var k = i
        while k < j - 1 and b[k] == 48:
            k += 1
        var m = j - k
        var limit = "9223372036854775808" if b[0] == 45 else "9223372036854775807"
        if m < 19 or (m == 19 and String(digits[byte=k:j]) <= limit):
            return digits
    if "." in digits or "e" in digits:
        var k = i
        var mant = 0
        while k < n and b[k] >= 48 and b[k] <= 57:
            k += 1
            mant += 1
        if k < n and b[k] == 46:
            k += 1
            while k < n and b[k] >= 48 and b[k] <= 57:
                k += 1
                mant += 1
        var valid = mant > 0
        if valid and k < n and (b[k] == 101 or b[k] == 69):
            k += 1
            if k < n and (b[k] == 43 or b[k] == 45):
                k += 1
            var ed = 0
            while k < n and b[k] >= 48 and b[k] <= 57:
                k += 1
                ed += 1
            valid = ed > 0
        valid = valid and k == n
        if valid:
            if "." in digits:
                return digits
            return digits + "_f64"
    var db = d.as_bytes()
    var dn = len(db)
    if dn < 2 or (db[0] != 34 and db[0] != 39) or db[dn - 1] != db[0]:
        return None
    var inner = String(d[byte=1:dn - 1])
    if "\\" in inner or "\"" in inner or "'" in inner:
        return None
    return String("String::from(\"" + inner + "\")")
