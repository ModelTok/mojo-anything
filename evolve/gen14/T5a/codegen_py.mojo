def _is_int(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s[byte=0] == "+" or s[byte=0] == "-":
        i = 1
        if s.byte_length() == 1:
            return False
    while i < s.byte_length():
        var c = s[byte=i]
        if c < "0" or c > "9":
            return False
        i += 1
    return True


def _is_float(s: String) -> Bool:
    if s.byte_length() == 0:
        return False
    var i = 0
    if s[byte=0] == "+" or s[byte=0] == "-":
        i = 1
    var digits = 0
    var dots = 0
    var exps = 0
    var exp_digits = 0
    var after_exp = False
    while i < s.byte_length():
        var c = s[byte=i]
        if c >= "0" and c <= "9":
            digits += 1
            if after_exp:
                exp_digits += 1
        elif c == ".":
            if dots > 0 or exps > 0:
                return False
            dots += 1
        elif c == "e" or c == "E":
            if exps > 0 or digits == 0:
                return False
            exps += 1
            after_exp = True
            if i + 1 < s.byte_length() and (s[byte=i + 1] == "+" or s[byte=i + 1] == "-"):
                i += 1
        else:
            return False
        i += 1
    if digits == 0:
        return False
    if exps > 0 and exp_digits == 0:
        return False
    return True


def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    if _is_int(digits):
        return digits
    if (digits.find(".") >= 0 or digits.find("e") >= 0) and _is_float(digits):
        if digits.find(".") >= 0:
            return digits
        return digits + "_f64"
    if d.byte_length() == 0:
        return None
    var quote = d[byte=0]
    if quote != "\"" and quote != "'":
        return None
    if d.byte_length() < 2:
        return None
    if d[byte=d.byte_length() - 1] != quote:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return None
    return "String::from(\"" + inner + "\")"
