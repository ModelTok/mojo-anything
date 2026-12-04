def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return String("true")
    if d == "False" or d == "false":
        return String("false")
    if d == "None":
        return None
    var digits = d.replace("_", "")
    try:
        _ = atol(digits)
        return digits
    except:
        pass
    var dot = digits.find(".") != -1
    if dot or digits.find("e") != -1:
        try:
            _ = atof(digits)
            return digits if dot else digits + "_f64"
        except:
            pass
    var n = d.byte_length()
    if n < 2:
        return None
    var q = String(d[byte=0:1])
    if (q != '"' and q != "'") or String(d[byte=n - 1 : n]) != q:
        return None
    var inner = String(d[byte=1 : n - 1])
    if inner.find("\\") != -1 or inner.find('"') != -1 or inner.find("'") != -1:
        return None
    return 'String::from("' + inner + '")'
