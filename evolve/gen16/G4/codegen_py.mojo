def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return "true"
    if d == "False" or d == "false":
        return "false"
    if d == "None":
        return None
    
    var digits = d
    var i = 0
    while i < digits.byte_length() and digits.as_bytes()[i] == b'_':
        i += 1
    digits = String(digits[byte=i:])
    
    try:
        atol(digits)
        return digits
    except:
        pass
    
    if digits.find(".") != -1 or digits.find("e") != -1:
        try:
            atof(digits)
            if digits.find(".") != -1:
                return digits
            else:
                return digits + "_f64"
        except:
            pass
            
    var first_char = None
    for c in d.codepoints():
        var s = String(c)
        if s == "\"" or s == "'":
            first_char = s
            break
    
    if not first_char:
        return None
    
    var quote = first_char
    var inner = d[byte=1 : d.byte_length() - 1]
    if inner.find("\\") != -1 or inner.find("\"") != -1 or inner.find("'") != -1:
        return None
    
    return "String::from(\"" + inner + "\")"
