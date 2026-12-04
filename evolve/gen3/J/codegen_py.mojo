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
        _ = Int(digits)
        return digits
    except:
        pass
    if "." in digits or "e" in digits:
        try:
            _ = Float64(digits)
            return digits if "." in digits else digits + "_f64"
        except:
            pass
    var n = d.byte_length()
    if n < 2:
        return None
    var q = String(d[byte=0:1])
    if (q != '"' and q != "'") or String(d[byte = n - 1 :]) != q:
        return None
    var inner = String(d[byte = 1 : n - 1])
    if "\\" in inner or '"' in inner or "'" in inner:
        return None
    return 'String::from("' + inner + '")'
