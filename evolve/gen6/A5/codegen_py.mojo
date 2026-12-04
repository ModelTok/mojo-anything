def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None

    var digits = d.replace("_", "")
    var n = digits.byte_length()
    var start = 0
    var negative = False
    if n > 0:
        var b0 = Int(digits.as_bytes()[0])
        if b0 == 43 or b0 == 45:
            negative = b0 == 45
            start = 1

    var int_ok = start < n
    var j = start
    while j < n:
        var b = Int(digits.as_bytes()[j])
        if b < 48 or b > 57:
            int_ok = False
            break
        j += 1

    if int_ok:
        var mag = String(digits[byte=start:])
        var z = 0
        while z < mag.byte_length() - 1 and Int(mag.as_bytes()[z]) == 48:
            z += 1
        mag = String(mag[byte=z:])
        var limit = "9223372036854775807"
        if negative:
            limit = "9223372036854775808"
        if mag.byte_length() > limit.byte_length():
            int_ok = False
        elif mag.byte_length() == limit.byte_length():
            var q = 0
            while q < mag.byte_length():
                var mb = Int(mag.as_bytes()[q])
                var lb = Int(limit.as_bytes()[q])
                if mb > lb:
                    int_ok = False
                    break
                if mb < lb:
                    break
                q += 1

    if int_ok:
        return digits

    if digits.find(".") >= 0 or digits.find("e") >= 0:
        var kn = digits.byte_length()
        var k = 0
        var ok = True
        if kn > 0:
            var fb = Int(digits.as_bytes()[0])
            if fb == 43 or fb == 45:
                k = 1
        var ip = k
        while k < kn:
            var b = Int(digits.as_bytes()[k])
            if b < 48 or b > 57:
                break
            k += 1
        var int_count = k - ip
        var frac_count = 0
        if k < kn and Int(digits.as_bytes()[k]) == 46:
            k += 1
            var fs = k
            while k < kn:
                var b = Int(digits.as_bytes()[k])
                if b < 48 or b > 57:
                    break
                k += 1
            frac_count = k - fs
        if int_count == 0 and frac_count == 0:
            ok = False
        if k < kn:
            var eb = Int(digits.as_bytes()[k])
            if eb == 101 or eb == 69:
                k += 1
                if k < kn:
                    var sb = Int(digits.as_bytes()[k])
                    if sb == 43 or sb == 45:
                        k += 1
                var es = k
                while k < kn:
                    var b = Int(digits.as_bytes()[k])
                    if b < 48 or b > 57:
                        break
                    k += 1
                if k == es:
                    ok = False
        if k != kn:
            ok = False
        if ok:
            if digits.find(".") >= 0:
                return digits
            return digits + "_f64"

    var quote = -1
    for c in d.codepoints():
        if c == 34 or c == 39:
            quote = c
        break
    if quote < 0:
        return None
    if d.byte_length() < 2:
        return None
    var qb = 34
    if quote == 39:
        qb = 39
    if Int(d.as_bytes()[0]) != qb or Int(d.as_bytes()[d.byte_length() - 1]) != qb:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    for c in inner.codepoints():
        if c == 92 or c == 34 or c == 39:
            return None
    return "String::from(\"" + inner + "\")"
