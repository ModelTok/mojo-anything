def parse_value(mut self, idf: String, mut index: Int, mut success: Bool, field_loc: Value) raises -> Value:
    var token: Token
    ref fo = field_loc.object()
    if "type" in fo:
        ref t = fo["type"]
        if t.is_string() and t.string() == "number":
            token = Token.NUMBER
        elif t.is_string() and t.string() == "integer":
            token = Token.INTEGER
        else:
            token = Token.STRING
    else:
        token = self.look_ahead(idf, index)

    if token == Token.STRING:
        var parsed_string = self.parse_string(idf, index)
        if "enum" in fo:
            for enum_str in fo["enum"].array():
                var s = enum_str.string().copy()
                if icompare(s, parsed_string):
                    return Value(s)
        elif icompare(parsed_string, "Autosize") or icompare(parsed_string, "Autocalculate"):
            if "anyOf" not in fo:
                self.errors_.append(
                    "Line: "
                    + String(self.cur_line_num)
                    + " Index: "
                    + String(self.index_into_cur_line)
                    + " - Field cannot be Autosize or Autocalculate"
                )
                return Value(parsed_string)
            # The generated schema's anyOf holds the enum second.
            if "default" in fo:
                return fo["anyOf"].array()[1].object()["enum"].array()[1].copy()
            return fo["anyOf"].array()[1].object()["enum"].array()[0].copy()
        return Value(parsed_string)
    if token == Token.NUMBER:
        return self.parse_number(idf, index)
    if token == Token.INTEGER:
        return self.parse_integer(idf, index)
    success = False
    return Value(None)
