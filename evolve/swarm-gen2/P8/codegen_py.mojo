def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    var digits = String(d.replace("_", ""))
    var is_int = True
    var i = 0
    var n = digits.byte_length()
    if n == 0:
        is_int = False
    if i < n and (digits.as_bytes()[i] == 45 or digits.as_bytes()[i] == 43):
        i += 1
    if i >= n:
        is_int = False
    while i < n:
        var b = digits.as_bytes()[i]
        if b < 48 or b > 57:
            is_int = False
            break
        i += 1
    if is_int:
        return digits
    var has_dot = digits.find(".") != -1
    var has_e = digits.find("e") != -1
    if has_dot or has_e:
        var is_float = True
        var j = 0
        var m = digits.byte_length()
        if j < m and (digits.as_bytes()[j] == 45 or digits.as_bytes()[j] == 43):
            j += 1
        var saw_digit = False
        while j < m:
            var b = digits.as_bytes()[j]
            if b >= 48 and b <= 57:
                saw_digit = True
            elif b == 46:
                pass
            elif b == 101 or b == 69:
                j += 1
                if j < m and (digits.as_bytes()[j] == 45 or digits.as_bytes()[j] == 43):
                    j += 1
                var exp_digit = False
                while j < m:
                    var eb = digits.as_bytes()[j]
                    if eb < 48 or eb > 57:
                        is_float = False
                        break
                    exp_digit = True
                    j += 1
                if not exp_digit:
                    is_float = False
                break
            else:
                is_float = False
                break
            j += 1
        if not saw_digit:
            is_float = False
        if is_float:
            return digits if has_dot else digits + "_f64"
    if d.byte_length() == 0:
        return None
    var quote = d.as_bytes()[0]
    if quote != 34 and quote != 39:
        return None
    if d.byte_length() < 2:
        return None
    if d.as_bytes()[d.byte_length() - 1] != quote:
        return None
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    return "String::from(\"" + inner + "\")"
