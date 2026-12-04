def rust_literal(default: String) -> Optional[String]:
    var d = String(default.strip())
    if d == "True" or d == "true":
        return Optional[String]("true")
    if d == "False" or d == "false":
        return Optional[String]("false")
    if d == "None":
        return Optional[String]()

    var digits = String("")
    for c in d.codepoint_slices():
        if String(c) != "_":
            digits += String(c)

    try:
        _ = Int(digits)
        return Optional[String](digits)
    except:
        pass

    if (digits.find(".") >= 0 or digits.find("e") >= 0):
        var is_float = True
        try:
            _ = Float64(digits)
        except:
            is_float = False
        if is_float:
            if digits.find(".") >= 0:
                return Optional[String](digits)
            return Optional[String](digits + "_f64")

    if d.byte_length() == 0:
        return Optional[String]()
    var quote = String(d[byte=0:1])
    if quote != "\"" and quote != "'":
        return Optional[String]()
    if d.byte_length() < 2 or String(d[byte=d.byte_length() - 1:]) != quote:
        return Optional[String]()
    var inner = String(d[byte=1:d.byte_length() - 1])
    if inner.find("\\") >= 0 or inner.find("\"") >= 0 or inner.find("'") >= 0:
        return Optional[String]()
    return Optional[String]("String::from(\"" + inner + "\")")
