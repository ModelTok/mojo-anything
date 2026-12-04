from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def list() raises -> String:
    return "{\"prompts\":[{\"name\":\"port_unit\",\"title\":" + write_string("Port one unit to Mojo") + ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.") + ",\"arguments\":[{\"name\":\"path\",\"description\":" + write_string("Repository root.") + ",\"required\":true},{\"name\":\"unit\",\"description\":" + write_string("Unit id from analyze; the best first port from `start_here` when omitted.") + ",\"required\":false}]},{\"name\":\"port_whole_app\",\"title\":" + write_string("Port a whole app to Mojo") + ",\"description\":" + write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.") + ",\"arguments\":[{\"name\":\"path\",\"description\":" + write_string("Repository root.") + ",\"required\":true}]}]}"

def body(markdown: String) -> String:
    var s = markdown.strip()
    if s.startswith("---\n"):
        var rest = s[byte=4:]
        var i = rest.find("\n---\n")
        if i >= 0:
            s = rest[byte=i + 5:]
    return s.strip()

def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var args = Dict[String, Value]()
    if v.is_object():
        args = v.object()
    var path = ""
    if "path" in args:
        var item = args["path"]
        if item.is_string():
            var p = item.string().strip()
            if p != "":
                path = p
    if path == "":
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit = ""
        if "unit" in args:
            var item = args["unit"]
            if item.is_string():
                var u = item.string().strip()
                if u != "":
                    unit = u
        var target = ""
        if unit != "":
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return "{\"description\":" + write_string(description) + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
