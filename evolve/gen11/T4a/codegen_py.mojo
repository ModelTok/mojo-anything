def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    var i = 0
    var n = digits.byte_length()
    if n == 0:
        return None
    var neg = False
    if digits.as_bytes()[0] == 43 or digits.as_bytes()[0] == 45:
        neg = digits.as_bytes()[0] == 45
        i = 1
        if i == n:
            return None
    var j = i
    while j < n and digits.as_bytes()[j] >= 48 and digits.as_bytes()[j] <= 57:
        j += 1
    if j == i or j != n:
        return None
    var val: Int = 0
    var overflow = False
    for k in range(i, n):
        var digit = Int(digits.as_bytes()[k]) - 48
        if val > 922337203685477580:
            overflow = True
            break
        if val == 922337203685477580:
            if neg:
                if digit > 8:
                    overflow = True
                    break
            else:
                if digit > 7:
                    overflow = True
                    break
        val = val * 10 + digit
    if overflow:
        return None
    if neg:
        val = -val
    if val < -9223372036854775808 or val > 9223372036854775807:
        return None
    return digits
    var has_dot = False
    var has_e = False
    for k in range(n):
        if digits.as_bytes()[k] == 46:
            has_dot = True
        if digits.as_bytes()[k] == 101 or digits.as_bytes()[k] == 69:
            has_e = True
    if not has_dot and not has_e:
        return None
    var k = 0
    if digits.as_bytes()[0] == 43 or digits.as_bytes()[0] == 45:
        k = 1
        if k == n:
            return None
    var seen_digit = False
    var seen_dot = False
    var seen_e = False
    var seen_exp_digit = False
    var seen_exp_sign = False
    while k < n:
        var c = digits.as_bytes()[k]
        if c >= 48 and c <= 57:
            if seen_e:
                seen_exp_digit = True
            else:
                seen_digit = True
        elif c == 46:
            if seen_dot or seen_e:
                return None
            seen_dot = True
        elif c == 101 or c == 69:
            if seen_e or not seen_digit:
                return None
            seen_e = True
        elif c == 43 or c == 45:
            if not seen_e or seen_exp_sign or seen_exp_digit:
                return None
            seen_exp_sign = True
        else:
            return None
        k += 1
    if not seen_digit:
        return None
    if seen_e and not seen_exp_digit:
        return None
    if has_dot:
        return digits
    return digits + "_f64"
    var quote = d.as_bytes()[0]
    if quote != 34 and quote != 39:
        return None
    if d.byte_length() < 2:
        return None
    if d.as_bytes()[d.byte_length() - 1] != quote:
        return None
    var inner = String(d[byte=1 : d.byte_length() - 1])
    for c in inner.codepoints():
        if c == 92 or c == 34 or c == 39:
            return None
    return "String::from(\"" + inner + "\")"
