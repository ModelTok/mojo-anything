def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = ""
    for c in d:
        if c != "_":
            digits += String(c)
    var i = 0
    var negative = False
    if i < digits.byte_length():
        var b = digits.as_bytes()[i]
        if b == 43 or b == 45:
            negative = b == 45
            i += 1
    if i < digits.byte_length():
        var ok = True
        for j in range(i, digits.byte_length()):
            var b = digits.as_bytes()[j]
            if b < 48 or b > 57:
                ok = False
                break
        if ok:
            try:
                var n = Int(digits)
                return digits
            except:
                pass
    var has_dot = digits.find(".") >= 0
    var has_e = digits.find("e") >= 0
    if has_dot or has_e:
        var j = 0
        if j < digits.byte_length():
            var b = digits.as_bytes()[j]
            if b == 43 or b == 45:
                j += 1
        var mantissa_digits = 0
        while j < digits.byte_length():
            var b = digits.as_bytes()[j]
            if b == 46:
                j += 1
                break
            if b < 48 or b > 57:
                break
            mantissa_digits += 1
            j += 1
        while j < digits.byte_length():
            var b = digits.as_bytes()[j]
            if b < 48 or b > 57:
                break
            mantissa_digits += 1
            j += 1
        if mantissa_digits > 0 and j < digits.byte_length():
            var b = digits.as_bytes()[j]
            if b == 101:
                j += 1
                if j < digits.byte_length():
                    var eb = digits.as_bytes()[j]
                    if eb == 43 or eb == 45:
                        j += 1
                var exp_digits = 0
                while j < digits.byte_length():
                    var eb = digits.as_bytes()[j]
                    if eb < 48 or eb > 57:
                        break
                    exp_digits += 1
                    j += 1
                if exp_digits > 0 and j == digits.byte_length():
                    return digits if has_dot else digits + "_f64"
    if d.byte_length() >= 2:
        var first = d.as_bytes()[0]
        if first == 34 or first == 39:
            var last = d.as_bytes()[d.byte_length() - 1]
            if last == first:
                var inner = d[byte=1:d.byte_length() - 1]
                if inner.find("\\") < 0 and inner.find("\"") < 0 and inner.find("'") < 0:
                    return "String::from(\"" + inner + "\")"
    return None
