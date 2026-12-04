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
    var data: List[dict] = []
    data.append({"name": "port_unit", "title": "Port one unit to Mojo", "description": "Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.", "arguments": [{"name": "path", "description": "Repository root.", "required": "true"}, {"name": "unit", "description": "Unit id from analyze; the best first port from `start_here` when omitted.", "required": "false"}]})
    data.append({"name": "port_whole_app", "title": "Port a whole app to Mojo", "description": "Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.", "arguments": [{"name": "path", "description": "Repository root.", "required": "true"}]})
    var obj = {"prompts": data.copy()}
    return write_string(obj)

def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var args = v.object()
    var path: String = ""
    if "path" in args:
        var p = args["path"]
        if p.is_string() and p.string().strip() != "":
            path = p.string()
    if path == "":
        raise Error("prompt `" + name + "` needs the `path` argument")
    
    var description: String = ""
    var text: String = ""
    if name == "port_unit":
        var unit_str: String = ""
        if "unit" in args:
            var u = args["unit"]
            if u.is_string() and u.string().strip() != "":
                unit_str = u.string()
        
        if unit_str != "":
            description = "Port one unit to Mojo"
            text = "Port the unit `" + unit_str + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            description = "Port one unit to Mojo"
            text = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        
        var skill_body = body(skill_file_text("SKILL.md"))
        text = skill_body + "\n\n---\n\nFollow the guide above. " + text + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        var skill_body = body(skill_file_text("SKILL.md"))
        var whole_body = body(skill_file_text("whole-app.md"))
        text = whole_body + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + skill_body + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")

    var result = {
        "description": description,
        "messages": [{
            "role": "user",
            "content": {
                "type": "text",
                "text": text
            }
        }],
    }
    return write_string(result)
