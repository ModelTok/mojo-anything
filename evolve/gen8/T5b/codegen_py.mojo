def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits = ""
    for c in d:
        if c != '_':
            digits += String(c)
    var n = digits.byte_length()
    var start = 0
    var neg = False
    if n > 0 and digits.startswith("-"):
        neg = True
        start = 1
    elif n > 0 and digits.startswith("+"):
        start = 1
    if start < n:
        var limit = 9223372036854775807
        if neg:
            limit += 1
        var v = 0
        var ok = True
        for i in range(start, n):
            var c = digits[i]
            if c < 48 or c > 57:
                ok = False
                break
            var digit = Int64(c) - 48
            if v > (limit - digit) // 10:
                ok = False
                break
            v = v * 10 + digit
        if ok:
            return digits
    var has_dot = digits.find(".") >= 0
    var has_e = digits.find("e") >= 0
    if has_dot or has_e:
        var j = 0
        if n > 0 and (digits.startswith("-") or digits.startswith("+")):
            j = 1
        var before = 0
        while j < n and digits[j] >= 48 and digits[j] <= 57:
            j += 1
            before += 1
        var after = 0
        if j < n and digits[j] == 46:
            j += 1
            while j < n and digits[j] >= 48 and digits[j] <= 57:
                j += 1
                after += 1
            if before + after == 0:
                j = -1
        elif before == 0:
            j = -1
        if j >= 0 and j < n:
            if digits[j] != 101:
                j = -1
            else:
                j += 1
                if j < n and (digits[j] == 43 or digits[j] == 45):
                    j += 1
                var exp_digits = 0
                while j < n and digits[j] >= 48 and digits[j] <= 57:
                    j += 1
                    exp_digits += 1
                if exp_digits == 0:
                    j = -1
        if j >= 0 and j == n:
            if has_dot:
                return digits
            return digits + "_f64"
    if d.byte_length() >= 2:
        var quote = d[0]
        if quote == 34 or quote == 39:
            if d[d.byte_length() - 1] == quote:
                var inner = d[1:d.byte_length() - 1]
                if inner.find("\\") < 0 and inner.find("\"") < 0 and inner.find("'") < 0:
                    return "String::from(\"" + inner + "\")"
    return None
