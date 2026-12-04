def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    if _is_i64(digits):
        return digits
    if (digits.find(".") != -1 or digits.find("e") != -1) and _is_f64(digits):
        return digits if digits.find(".") != -1 else digits + "_f64"
    if d.byte_length() == 0:
        return None
    var q = d.as_bytes()[0]
    if q != 34 and q != 39:
        return None
    if d.byte_length() < 2 or d.as_bytes()[d.byte_length() - 1] != q:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find('"') != -1 or inner.find("'") != -1:
        return None
    return 'String::from("' + inner + '")'

def _is_i64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
        if n == 1:
            return False
    for j in range(i, n):
        var b = s.as_bytes()[j]
        if b < 48 or b > 57:
            return False
    try:
        _ = atol(s)
        return True
    except:
        return False

def _is_f64(s: String) -> Bool:
    var n = s.byte_length()
    if n == 0:
        return False
    var i = 0
    if s.as_bytes()[0] == 43 or s.as_bytes()[0] == 45:
        i = 1
    var digits = 0
    var dots = 0
    var exps = 0
    var exp_digits = 0
    var exp_sign = False
    var seen_dot = False
    var seen_exp = False
    for j in range(i, n):
        var b = s.as_bytes()[j]
        if b >= 48 and b <= 57:
            digits += 1
            if seen_exp:
                exp_digits += 1
        elif b == 46:
            if seen_dot or seen_exp:
                return False
            seen_dot = True
            dots += 1
        elif b == 101 or b == 69:
            if seen_exp or digits == 0:
                return False
            seen_exp = True
            exps += 1
        elif b == 43 or b == 45:
            if not seen_exp or exp_digits > 0 or exp_sign:
                return False
            exp_sign = True
        else:
            return False
    if digits == 0:
        return False
    if seen_exp and exp_digits == 0:
        return False
    return True
