def try_parse_i64(s: String) -> Optional[Int64]:
    try:
        return Int64(s)
    except:
        return None

def try_parse_f64(s: String) -> Optional[Float64]:
    try:
        return Float64(s)
    except:
        return None

def rust_literal(default: String) -> Optional[String]:
    var d: String = String(default.strip())
    if d == "True" or d == "true": return Some("true")
    if d == "False" or d == "false": return Some("false")
    if d == "None": return None
    var digits: String = d.replace("_", "")
    var i64_res = try_parse_i64(digits)
    if i64_res != None: return Some(digits)
    if digits.find(".") != -1 or digits.find("e") != -1:
        var f64_res = try_parse_f64(digits)
        if f64_res != None:
            if digits.find(".") != -1: return Some(digits)
            else: return Some(digits + "_f64")
    if d.byte_length() > 0:
        var first_char = d[byte=0]
        if first_char == '"' or first_char == "'":
            var inner = String(d[byte=1 : d.byte_length() - 1])
            if inner.find("\\") == -1 and inner.find('"') == -1 and inner.find("'") == -1:
                return Some("String::from(\"" + inner + "\")")
    return None
