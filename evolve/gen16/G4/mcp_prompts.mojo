def body(markdown: String) -> String:
    var s = markdown
    if s.starts_with("---\n"):
        s = String(s[byte=4:])
    var split = s.split("\n---\n")
    if split.byte_length() > 1:
        s = String(split[1])
    return String(s.strip())

from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def list() raises -> String:
    var v = Value()
    var prompts = List[Value]()
    
    var p1 = Value()
    p1.set("name", "port_unit")
    p1.set("title", "Port one unit to Mojo")
    p1.set("description", "Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.")
    var args1 = List[Value]()
    var a1 = Value()
    a1.set("name", "path")
    a1.set("description", "Repository root.")
    a1.set("required", True)
    args1.append(a1)
    var a2 = Value()
    a2.set("name", "unit")
    a2.set("description", "Unit id from analyze; the best first port from `start_here` when omitted.")
    a2.set("required", False)
    args1.append(a2)
    p1.set("arguments", args1)
    prompts.append(p1)

    var p2 = Value()
    p2.set("name", "port_whole_app")
    p2.set("title", "Port a whole app to Mojo")
    p2.set("description", "Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.")
    var args2 = List[Value]()
    var a3 = Value()
    a3.set("name", "path")
    a3.set("description", "Repository root.")
    a3.set("required", True)
    args2.append(a3)
    p2.set("arguments", args2)
    prompts.append(p2)

    v.set("prompts", prompts)
    return write_string(v.to_json())

def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var path = ""
    if args.is_object():
        var obj = args.object()
        if "path" in obj:
            var p_val = obj["path"]
            if p_val.is_string():
                path = p_val.string()
                if path.strip().byte_length() == 0:
                    path = ""
        else:
            raise Error("prompt `" + name + "` needs the `path` argument")
    else:
        raise Error("prompt `" + name + "` needs the `path` argument")

    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")

    var description = ""
    var text = ""

    if name == "port_unit":
        var unit_str = ""
        if args.is_object():
            var obj = args.object()
            if "unit" in obj:
                var u_val = obj["unit"]
                if u_val.is_string():
                    unit_str = u_val.string()
                    if unit_str.strip().byte_length() > 0:
                        unit_str = unit_str.strip()
        
        var target = ""
        if unit_str.byte_length() > 0:
            target = "Port the unit `" + unit_str + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        
        description = "Port one unit to Mojo"
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."

    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")

    var res = Value()
    res.set("description", description)
    var messages = List[Value]()
    var msg = Value()
    msg.set("role", "user")
    var content = Value()
    content.set("type", "text")
    content.set("text", text)
    msg.set("content", content)
    messages.append(msg)
    res.set("messages", messages)
    
    return write_string(res.to_json())
