def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true": return Some("true")
    if d == "False" or d == "false": return Some("false")
    if d == "None": return None
    var digits = String("")
    for i in range(d.byte_length()):
        var c = d[byte=i]
        if c != 45:
            digits = digits + String(d[byte=i : i+1])
    var ok_i64 = True
    if digits.byte_length() == 0:
        ok_i64 = False
    else:
        var start = 0
        if digits[byte=0] == 43 or digits[byte=0] == 45:
            start = 1
        if digits.byte_length() == start:
            ok_i64 = False
        else:
            for i in range(start, digits.byte_length()):
                var c = digits[byte=i]
                if not (c >= 48 and c <= 57):
                    ok_i64 = False
                    break
    if ok_i64:
        return Some(digits)
    var has_dot = digits.find(".") != -1
    var has_e = digits.find("e") != -1 or digits.find("E") != -1
    if has_dot or has_e:
        var ok_f64 = True
        var dot_count = 0
        var e_count = 0
        var digit_count = 0
        var start = 0
        if digits.byte_length() > 0 and (digits[byte=0] == 43 or digits[byte=0] == 45):
            start = 1
        for i in range(start, digits.byte_length()):
            var c = digits[byte=i]
            if c == 46:
                dot_count += 1
            elif c == 101 or c == 69:
                e_count += 1
            elif c >= 48 and c <= 57:
                digit_count += 1
            elif c == 43 or c == 45:
                if e_count == 0:
                    ok_f64 = False
                    break
            else:
                ok_f64 = False
                break
        if dot_count > 1 or e_count > 1 or digit_count == 0:
            ok_f64 = False
        if ok_f64:
            if has_dot: return Some(digits)
            else: return Some(digits + "_f64")
    if d.byte_length() >= 2:
        var first = d[byte=0]
        var last = d[byte=d.byte_length()-1]
        if first == 34 or first == 39:
            if first == last:
                var inner = String(d[byte=1 : d.byte_length()-1])
                if inner.find('\\') == -1 and inner.find('"') == -1 and inner.find('\'') == -1:
                    return Some("String::from(\"" + inner + "\")")
    return None
