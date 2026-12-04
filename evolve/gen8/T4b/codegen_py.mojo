def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    var bd = digits.as_bytes()
    var nd = digits.byte_length()
    var s0 = 1 if nd > 0 and (bd[0] == 43 or bd[0] == 45) else 0
    var neg = nd > 0 and bd[0] == 45
    var ok_int = nd > s0
    for j in range(s0, nd):
        if bd[j] < 48 or bd[j] > 57:
            ok_int = False
    var z = s0
    while z < nd and bd[z] == 48:
        z += 1
    var sig = nd - z
    var limit = "9223372036854775808" if neg else "9223372036854775807"
    if ok_int and (sig < 19 or (sig == 19 and String(digits[byte=z:]) <= limit)):
        return digits
    var k = s0
    var mant = 0
    while k < nd and bd[k] >= 48 and bd[k] <= 57:
        k += 1
        mant += 1
    if k < nd and bd[k] == 46:
        k += 1
        while k < nd and bd[k] >= 48 and bd[k] <= 57:
            k += 1
            mant += 1
    var ok_f = mant > 0
    if k < nd and (bd[k] == 101 or bd[k] == 69):
        k += 1
        if k < nd and (bd[k] == 43 or bd[k] == 45):
            k += 1
        var ed = 0
        while k < nd and bd[k] >= 48 and bd[k] <= 57:
            k += 1
            ed += 1
        ok_f = ok_f and ed > 0
    ok_f = ok_f and k == nd
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and ok_f:
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"
    var n = d.byte_length()
    if n < 2:
        return None
    var db = d.as_bytes()
    var q = db[0]
    if (q != 34 and q != 39) or db[n - 1] != q:
        return None
    var inner = String(d[byte=1:n - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
