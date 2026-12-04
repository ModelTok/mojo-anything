from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def list() raises -> String:
    return "{\"prompts\":[{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\",\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]},{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\",\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}]}"

def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path: Optional[String] = None
    var unit: Optional[String] = None
    if arguments.is_object():
        var obj = arguments.object().copy()
        if "path" in obj:
            var item = obj["path"].copy()
            if item.is_string():
                var s = String(item.string().strip())
                if s.byte_length() > 0:
                    path = s
        if "unit" in obj:
            var item = obj["unit"].copy()
            if item.is_string():
                var s = String(item.string().strip())
                if s.byte_length() > 0:
                    unit = s
    if not path:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var p = path.value()
    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target = "Port one unit of the repository at " + p + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        if unit:
            target = "Port the unit `" + unit.value() + "` of the repository at " + p + " to Mojo with mojo-anything."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + p + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return "{\"description\":" + write_string(description) + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"

def body(markdown: String) raises -> String:
    if not markdown.startswith("---\n"):
        return String(markdown.strip())
    var rest = markdown[byte=4:]
    var i = rest.find("\n---\n")
    if i == -1:
        return String(markdown.strip())
    return String(rest[byte=i + 5:].strip())
