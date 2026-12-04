from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def body(markdown: String) -> String:
    var s = markdown
    if s.startswith("---\n"):
        var rest = s[byte=4:]
        var j = rest.find("\n---\n")
        if j >= 0:
            return String(rest[byte=j + 5:].strip())
        return String(markdown.strip())
    var i = s.find("\n---\n")
    if i >= 0:
        return String(s[byte=i + 5:].strip())
    return String(s.strip())

def arg(v: Value, key: String) raises -> String:
    if not v.is_object():
        return ""
    if key not in v.object():
        return ""
    var item = v.object()[key]
    if not item.is_string():
        return ""
    var t = item.string().strip()
    if t.byte_length() == 0:
        return ""
    return t

def list() raises -> String:
    var out = "{\"prompts\":["
    out += "{\"name\":" + write_string("port_unit") + ",\"title\":" + write_string("Port one unit to Mojo") + ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.") + ",\"arguments\":["
    out += "{\"name\":" + write_string("path") + ",\"description\":" + write_string("Repository root.") + ",\"required\":true}"
    out += ",{\"name\":" + write_string("unit") + ",\"description\":" + write_string("Unit id from analyze; the best first port from `start_here` when omitted.") + ",\"required\":false}"
    out += "]}"
    out += ",{\"name\":" + write_string("port_whole_app") + ",\"title\":" + write_string("Port a whole app to Mojo") + ",\"description\":" + write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.") + ",\"arguments\":["
    out += "{\"name\":" + write_string("path") + ",\"description\":" + write_string("Repository root.") + ",\"required\":true}"
    out += "]}"
    out += "]}"
    return out

def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var path = arg(v, "path")
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit = arg(v, "unit")
        var target = ""
        if unit.byte_length() > 0:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n--
