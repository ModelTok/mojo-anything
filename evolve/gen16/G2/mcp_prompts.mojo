from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def body(markdown: String) -> String:
    var s = markdown
    if s.starts_with("---\n"):
        s = s[4:]
    var parts = s.split("\n---\n")
    if parts.byte_length() > 1:
        var parts_list = List[String]()
        for p in parts:
            parts_list.append(String(p))
        if parts_list.len() > 1:
            s = parts_list[1]
    return String(s.strip())

def list() raises -> String:
    var v = Value()
    var obj = v.object()
    var prompts = List[Value]()
    
    var p1 = Value()
    var o1 = p1.object()
    o1["name"] = "port_unit"
    o1["title"] = "Port one unit to Mojo"
    o1["description"] = "Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate."
    var args1 = List[Value]()
    var a1 = Value()
    var oa1 = a1.object()
    oa1["name"] = "path"
    oa1["description"] = "Repository root."
    oa1["required"] = True
    args1.append(a1)
    var a2 = Value()
    var oa2 = a2.object()
    oa2["name"] = "unit"
    oa2["description"] = "Unit id from analyze; the best first port from `start_here` when omitted."
    oa2["required"] = False
    args1.append(a2)
    o1["arguments"] = args1
    prompts.append(p1)

    var p2 = Value()
    var o2 = p2.object()
    o2["name"] = "port_whole_app"
    o2["title"] = "Port a whole app to Mojo"
    o2["description"] = "Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift."
    var args2 = List[Value]()
    var a3 = Value()
    var oa3 = a3.object()
    oa3["name"] = "path"
    oa3["description"] = "Repository root."
    oa3["required"] = True
    args2.append(a3)
    o2["arguments"] = args2
    prompts.append(p2)

    obj["prompts"] = prompts
    return write_string(v.to_json())

def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var obj = args.object()
    var path_val = obj["path"]
    if not path_val.is_string() or path_val.string().strip() == "":
        raise Error("prompt `" + name + "` needs the `path` argument")
    var path_str = path_val.string()
    
    var description = ""
    var text = ""
    
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit_val = obj["unit"]
        var target = ""
        if unit_val.is_string() and unit_val.string().strip() != "":
            target = "Port the unit `" + unit_val.string() + "` of the repository at " + path_str + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path_str + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        var skill = skill_file_text("SKILL.md")
        text = body(skill) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        var skill = skill_file_text("SKILL.md")
        var whole = skill_file_text("whole-app.md")
        text = body(whole) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path_str + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    
    var res = Value()
    var res_obj = res.object()
    res_obj["description"] = description
    var messages = List[Value]()
    var m1 = Value()
    var mo1 = m1.object()
    mo1["role"] = "user"
    var content = Value()
    var co1 = content.object()
    co1["type"] = "text"
    var inner_content = Value()
    var ico1 = inner_content.object()
    ico1["text"] = text
    co1["content"] = inner_content
    m1["content"] = content
    messages.append(m1)
    res_obj["messages"] = messages
    return write_string(res.to_json())
