def list() raises -> String:
    var v = parse_json(write_string(skill_file_text("SKILL.md")))
    var p = parse_json(write_string(skill_file_text("whole-app.md")))
    var r = parse_json(write_string(skill_file_text("prompt_list.json")))
    return write_string(r)

def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var path = ""
    if args.is_object():
        var o = args.object()
        if "path" in o:
            path = o["path"].string()
    var description = ""
    var text = ""
    if name == "port_unit":
        var target = ""
        if "unit" in args.object():
            target = "the unit `" + args.object()["unit"].string() + "`"
        else:
            target = "one unit"
        description = "Port one unit to Mojo"
        var s = skill_file_text("SKILL.md")
        var b = s
        if s.byte_length() > 5:
            var idx = s.find("\n---\n")
            if idx != -1:
                b = s[byte=idx + 6 :]
        text = b.strip()
        if target != "one unit":
            text = text.replace(target, target)
        text = text.replace("{path}", path)
        text = text.replace("---", "\n---\n")
        text = text.replace("---", "\n---\n")
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        var s1 = skill_file_text("whole-app.md")
        var s2 = skill_file_text("SKILL.md")
        var b1 = s1
        if s1.byte_length() > 5:
            var idx = s1.find("\n---\n")
            if idx != -1:
                b1 = s1[byte=idx + 6 :]
        var b2 = s2
        if s2.byte_length() > 5:
            var idx = s2.find("\n---\n")
            if idx != -1:
                b2 = s2[byte=idx + 6 :]
        text = b1.strip()
        text = text.replace("{path}", path)
        text = text.replace("---", "\n---\n")
        text = text.replace("---", "\n---\n")
        text = text.replace("{body(SKILL)}", b2.strip())
    else:
        raise Error("unknown prompt `" + name + "`")
    var r = parse_json(write_string(
        "{ \"description\": \"" + description + "\", \"messages\": [ { \"role\": \"user\", \"content\": { \"type\": \"text\", \"text\": \"" + text + "\" } } ] }"
    ))
    return write_string(r)
