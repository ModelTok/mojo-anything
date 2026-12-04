def parse_object(
    mut self, idf: String, mut index: Int, mut success: Bool, legacy_idd: Value, schema_obj_loc: Value, idfObjectCount: Int
) raises -> Value:
    var root = Object()
    var extensible = Object()
    var array_of_extensions = Array()
    var extension_key = String("")
    var legacy_idd_index = 0
    var extensible_index = 0
    success = True
    var was_value_parsed = False
    ref legacy_idd_fields_array = legacy_idd.object()["fields"].array()
    var has_extensibles = "extensibles" in legacy_idd.object()

    ref schema_patternProperties = schema_obj_loc.object()["patternProperties"].object()
    var patternProperty: String
    if ".*" in schema_patternProperties:
        patternProperty = ".*"
    elif "^.*\\S.*$" in schema_patternProperties:
        patternProperty = "^.*\\S.*$"
    else:
        raise Error('The patternProperties value is not a valid choice (".*", "^.*\\S.*$")')
    ref schema_obj_props = schema_patternProperties[patternProperty].object()["properties"].object()

    if has_extensibles:
        if "extension" not in legacy_idd.object():
            self.errors_.append('"extension" key not found in schema. Need to add to list in modify_schema.py.')
            success = False
            return Value(root^)
        extension_key = legacy_idd.object()["extension"].string().copy()

    root["idf_order"] = Value(idfObjectCount)

    var has_min_fields = "min_fields" in schema_obj_loc.object()

    index += 1

    while True:
        var token = self.look_ahead(idf, index)
        root["idf_max_fields"] = Value(legacy_idd_index)
        root["idf_max_extensible_fields"] = Value(extensible_index)
        if token == Token.NONE:
            success = False
            return Value(root^)
        if token == Token.END:
            return Value(root^)
        if token == Token.COMMA or token == Token.SEMICOLON:
            if not was_value_parsed:
                var ext_size = 0
                if legacy_idd_index >= len(legacy_idd_fields_array):
                    ext_size = len(legacy_idd.object()["extensibles"].array())
                    extensible_index += 1
                if ext_size != 0 and extensible_index % ext_size == 0:
                    array_of_extensions.append(Value(extensible.copy()))
                    extensible = Object()
            legacy_idd_index += 1
            was_value_parsed = False
            _ = self.next_token(idf, index)
            if token == Token.SEMICOLON:
                var min_fields = 0
                if has_min_fields:
                    ref mf = schema_obj_loc.object()["min_fields"]
                    min_fields = Int(mf.float()) if mf.is_float() else Int(mf.int())
                if legacy_idd_index < min_fields:
                    legacy_idd_index = min_fields
                if len(extensible) != 0:  # cleared in the C++ too, but nothing reads it after the break
                    array_of_extensions.append(Value(extensible.copy()))
                root["idf_max_fields"] = Value(legacy_idd_index)
                root["idf_max_extensible_fields"] = Value(extensible_index)
                break
        elif token == Token.EXCLAMATION:
            self.eat_comment(idf, index)
        elif legacy_idd_index >= len(legacy_idd_fields_array):
            if not has_extensibles:
                self.errors_.append(
                    "Line: "
                    + String(self.cur_line_num)
                    + " Index: "
                    + String(self.index_into_cur_line)
                    + " - Object contains more field values than maximum number of IDD fields and is not extensible."
                )
                success = False
                return Value(root^)
            ref legacy_idd_extensibles_array = legacy_idd.object()["extensibles"].array()
            var size = len(legacy_idd_extensibles_array)
            var field_name = legacy_idd_extensibles_array[extensible_index % size].string().copy()
            ref schema_obj_extensions = schema_obj_props[extension_key].object()["items"].object()["properties"].object()
            var val = self.parse_value(idf, index, success, schema_obj_extensions[field_name])
            if not success:
                return Value(root^)
            extensible[field_name] = val^
            was_value_parsed = True
            extensible_index += 1
            if extensible_index != 0 and extensible_index % size == 0:
                array_of_extensions.append(Value(extensible.copy()))
                extensible = Object()
        else:
            was_value_parsed = True
            var field = legacy_idd_fields_array[legacy_idd_index].string().copy()
            if field not in schema_obj_props:
                if field == "name":
                    root[field] = Value(self.parse_string(idf, index))
                else:
                    self.errors_.append("Line: " + String(self.cur_line_num) + ' - Field "' + field + '" was not found.')
            else:
                var val = self.parse_value(idf, index, success, schema_obj_props[field])
                if not success:
                    return Value(root^)
                root[field] = val^
            if not success:
                return Value(root^)
    if len(array_of_extensions) != 0:
        root[extension_key] = Value(array_of_extensions^)
    return Value(root^)
