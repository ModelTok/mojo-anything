def parse_idf(mut self, idf: String, mut index: Int, mut success: Bool, schema: Value) raises -> Value:
    var root = Value(None)
    ref schema_properties = schema.object()["properties"].object()

    for kv in schema_properties.items():
        var key = IdfParser.convertToUpper(kv.key)
        if key not in self.objectTypeMap:  # emplace keeps an entry already there
            self.objectTypeMap[key] = kv.key.copy()

    var b = idf.as_bytes()
    if self.idf_size > 3:
        # UTF-8 Byte Order Mark
        if b[0] == 0xEF and b[1] == 0xBB and b[2] == 0xBF:
            index += 3
            self.index_into_cur_line += 3

    var idfObjectCount = 0
    while True:
        var token = self.look_ahead(idf, index)
        if token == Token.END:
            break
        if token == Token.NONE:
            success = False
            return root^
        if token == Token.SEMICOLON:
            _ = self.next_token(idf, index)
            continue
        if token == Token.COMMA:
            self.errors_.append(
                "Line: " + String(self.cur_line_num) + " Index: " + String(self.index_into_cur_line) + " - Extraneous comma found."
            )
            success = False
            return root^
        if token == Token.EXCLAMATION:
            self.eat_comment(idf, index)
        else:
            idfObjectCount += 1
            var parsed_obj_name = self.parse_string(idf, index)
            var obj_name = self.normalizeObjectType(parsed_obj_name)
            if len(obj_name.as_bytes()) == 0:
                self.errors_.append(
                    "Line: "
                    + String(self.cur_line_num)
                    + " Index: "
                    + String(self.index_into_cur_line)
                    + ' - "'
                    + parsed_obj_name
                    + '" is not a valid Object Type.'
                )
                while token != Token.SEMICOLON and token != Token.END:
                    token = self.next_token(idf, index)
                continue

            var object_success = True
            ref obj_loc = schema_properties[obj_name]
            ref legacy_idd = obj_loc.object()["legacy_idd"]
            var obj = self.parse_object(idf, index, object_success, legacy_idd, obj_loc, idfObjectCount)
            if not object_success:
                # idf.find_first_of('\n', beginning_of_line_index), and the line up to it less one character
                var found_index = -1
                var k = self.beginning_of_line_index
                while k < len(b):
                    if b[k] == 10:
                        found_index = k
                        break
                    k += 1
                var line = String("")
                if found_index != -1:
                    var count = found_index - self.beginning_of_line_index - 1
                    var stop = len(b)  # a count below zero wraps to npos in the C++: the rest
                    if count >= 0:
                        stop = min(self.beginning_of_line_index + count, len(b))
                    line = String(idf[byte = self.beginning_of_line_index : stop])
                self.errors_.append(
                    "Line: "
                    + String(self.cur_line_num)
                    + " Index: "
                    + String(self.index_into_cur_line)
                    + ' - Error parsing "'
                    + obj_name
                    + '". Error in following line.'
                )
                self.errors_.append("~~~ " + line)
                success = False
                continue

            var count = 0
            if root.is_object() and obj_name in root.object():
                count = len(root.object()[obj_name].object())
            var name = obj_name + " " + String(count + 1)

            if not obj.is_null():
                # If you find a name field, use that
                if "name" in obj.object():
                    name = obj.object()["name"].string().copy()
                    obj.object().pop("name")
                elif "name" in obj_loc.object():
                    # Let it slide, as a blank string, to be handled in the appropriate GetInput routine
                    name = String("")

            if not root.is_object():
                root = Value(Object())
            if obj_name not in root.object():
                root.object()[obj_name] = Value(Object())
            if name in root.object()[obj_name].object():
                self.errors_.append(
                    'Duplicate name found for object of type "' + obj_name + '" named "' + name + '". Overwriting existing object.'
                )
            root.object()[obj_name].object()[name] = obj^

    return root^
