def rust_literal(default: String) -> Optional[String]:
    var d = default.strip()
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    
    var digits = d.replace("_", "")
    
    try:
        var _ = int(digits)
        return digits
    except:
        pass
    
    if digits.find(".") != -1 or digits.find("e") != -1:
        try:
            var _ = float(digits)
            if digits.find(".") != -1:
                return digits
            else:
                return digits + "_f64"
        except:
            pass
            
    if d.byte_length() > 0:
        var first = d.as_bytes()[0]
        if first == 34 or first == 39:
            var inner = String(d[byte=1 : d.byte_length() - 1])
            if inner.find("\\") == -1 and inner.find("\"") == -1 and inner.find("'") == -1:
                return "String::from(\"" + inner + "\")"
    
    return None
