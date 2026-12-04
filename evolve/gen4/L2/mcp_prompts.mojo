from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def body(markdown: String) -> String:
    var s: String = markdown
    if s.startswith("---\n"):
        s = String(s[4:])
    idx = s.find("\n---\n")
    if idx != -1:
        s = String(s[idx + 5:])
    return s.strip()

def list() raises -> String:
    var json_obj = Value()
    var obj = json_obj.object()
    var prompts = []
    var p1 = {"name": "port_unit", "title": "Port one unit to Mojo", "description": "Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.", "arguments": [{"name": "path", "description": "Repository root.", "required": "true"}, {"name": "unit", "description": "Unit id from analyze; the best first port from `start_here` when omitted.", "required": "false"}]}
    prompts.append(p1.copy())
    var p2 = {"name": "port_whole_app", "title": "Port a whole app to Mojo", "description": "Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.", "arguments": [{"name": "path", "description": "Repository root.", "required": "true"}]}
    prompts.append(p2.copy())
    obj["prompts"] = prompts
    var res = write_string(json_obj.to_string())
    return res

def get(name: String, arguments_json: String) raises -> String:
    var args_val = parse_json(arguments_json)
    var path = ""
    if args_val.is_object():
        var obj = args_val.object()
        if "path" in obj:
            var p = obj["path"]
            if p.is_string():
                var s = p.string()
                if s.strip() != "":
                    path = s
    
    if path == "":
        raise Error("prompt `" + name + "` needs the `path` argument")
    
    var description = ""
    var text = ""
    
    if name == "port_unit":
        var unit_str = ""
        if args_val.is_object():
            var obj = args_val.object()
            if "unit" in obj:
                var u = obj["unit"]
                if u.is_string():
                    var s = u.string()
                    if s.strip() != "":
                        unit_str = s
        
        if unit_str != "":
            var target = "Port the unit `" + unit_str + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            var target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        
        description = "Port one unit to Mojo"
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
        
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("whole-app.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    
    var result_val = Value()
    var res_obj = result_val.object()
    res_obj["description"] = description
    var messages = []
    var msg = {"role": "user", "content": {"type": "text", "text": text}}
    messages.append(msg.copy())
    res_obj["messages"] = messages
    var final_str = write_string(result_val.to_string())
    return final_str
