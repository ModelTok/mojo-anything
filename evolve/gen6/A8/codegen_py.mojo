def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits = d.replace("_", "")
    var n = digits.byte_length()
    var b = digits.as_bytes()
    var s = 0
    if n > 0 and (b[0] == 43 or b[0] == 45):
        s = 1
    var alld = n > s
    for i in range(s, n):
        if b[i] < 48 or b[i] > 57:
            alld = False
    if alld:
        try:
            _ = atol(digits)
            return digits
        except:
            pass
    var dot = "." in digits
    if dot or "e" in digits:
        var nd = 0
        var seen_e = False
        var seen_dot = False
        var valid = True
        var i = s
        var ed = 0
        while i < n:
            var c = b[i]
            if c >= 48 and c <= 57:
                if seen_e:
                    ed += 1
                else:
                    nd += 1
            elif c == 46 and not seen_dot and not seen_e:
                seen_dot = True
            elif (c == 101 or c == 69) and not seen_e and nd > 0:
                seen_e = True
                if i + 1 < n and (b[i + 1] == 43 or b[i + 1] == 45):
                    i += 1
            else:
                valid = False
            i += 1
        if valid and nd > 0 and (not seen_e or ed > 0):
            if dot:
                return digits
            return digits + "_f64"
    if d.byte_length() < 2:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    var m = d.byte_length()
    if d.as_bytes()[m - 1] != q:
        return None
    var inner = String(d[byte=1 : m - 1])
    if "\\" in inner or '"' in inner or "'" in inner:
        return None
    return 'String::from("' + inner + '")'
