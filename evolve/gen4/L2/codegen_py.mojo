def rust_literal(default: String) -> (String?, Bool):
    var d = default.strip()
    if d == "True" or d == "true":
        return "true", True
    if d == "False" or d == "false":
        return "false", True
    if d == "None":
        return None, False
    var digits = ""
    for i in range(d.byte_length()):
        if d[i] != '_':
            digits += d[i]
    if digits.byte_length() > 0:
        var i64_res = digits.parse_i64()
        if i64_res != None:
            return digits, True
        if "." in digits or "e" in digits:
            var f64_res = digits.parse_f64()
            if f64_res != None:
                if "." in digits:
                    return digits, True
                else:
                    return digits + "_f64", True
    if d.byte_length() > 1:
        var first = d[0]
        if first == '"' or first == '\'':
            var inner = String(d[1 : d.byte_length() - 1])
            if "\\" not in inner and '"' not in inner and "'" not in inner:
                return "String::from(\"" + inner + "\")", True
    return None, False
