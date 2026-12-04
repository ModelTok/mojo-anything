from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def body(markdown: String) -> String:
    if markdown.startswith("---\n"):
        var rest = String(markdown[byte=4:])
        var idx = rest.find("\n---\n")
        if idx != -1:
            return String(rest[byte=idx+5:].strip())
    return String(markdown.strip())

def list() raises -> String:
    return '{"prompts": [{"name": "port_unit", "title": "Port one unit to Mojo", "description": "Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.", "arguments": [{"name": "path", "description": "Repository root.", "required": true}, {"name": "unit", "description": "Unit id from analyze; the best first port from `start_here` when omitted.", "required": false}]}, {"name": "port_whole_app", "title": "Port a whole app to Mojo", "description": "Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.", "arguments": [{"name": "path", "description": "Repository root.", "required": true}]}]}'

def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var path = ""
    var unit = ""
    if v.is_object():
        var obj = v.object()^
        if "path" in obj:
            var p = obj["path"]^
            if p.is_string():
                path = p.string()
        if "unit" in obj:
            var u = obj["unit"]^
            if u.is_string():
                unit = u.string()
    
    if path.strip() == "":
        raise Error("prompt `" + name + "` needs the `path` argument")
    
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        if unit != "":
            text = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            text = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        var skill = skill_file_text("SKILL.md")
        text = body(skill) + "\n\n---\n\nFollow the guide above. " + text + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        var skill = skill_file_text("SKILL.md")
        var whole = skill_file_text("whole-app.md")
        text = body(whole) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    
    var text_json = write_string(text)
    return '{"description": "' + description + '", "messages": [{"role": "user", "content": {"type": "text", "text": ' + text_json + '}}]}'
