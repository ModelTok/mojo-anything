from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def _body(markdown: String) -> String:
    var text = markdown
    if text.startswith("---\n"):
        var rest = text[4:]
        var i = rest.find("\n---\n")
        if i >= 0:
            text = rest[i + 5:]
    return String(text.strip())


def list() raises -> String:
    var j = "{\"prompts\":["
    j += "{\"name\":" + write_string("port_unit")
    j += ",\"title\":" + write_string("Port one unit to Mojo")
    j += ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.")
    j += ",\"arguments\":["
    j += "{\"name\":" + write_string("path") + ",\"description\":" + write_string("Repository root.") + ",\"required\":true}"
    j += ",{\"name\":" + write_string("unit") + ",\"description\":" + write_string("Unit id from analyze; the best first port from `start_here` when omitted.") + ",\"required\":false}"
    j += "]}"
    j += ",{\"name\":" + write_string("port_whole_app")
    j += ",\"title\":" + write_string("Port a whole app to Mojo")
    j += ",\"description\":" + write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.")
    j += ",\"arguments\":["
    j += "{\"name\":" + write_string("path") + ",\"description\":" + write_string("Repository root.") + ",\"required\":true}"
    j += "]}"
    j += "]}"
    return j


def get(name: String, arguments_json: String) raises -> String:
    var value = parse_json(arguments_json)
    var path = ""
    if value.is_object():
        if "path" in value.object():
            ref item = value.object()["path"]
            if item.is_string():
                var s = item.string()
                if not String(s.strip()).is_empty():
                    path = s
    if path.is_empty():
        raise Error("prompt `" + name + "` needs the `path` argument")
    var unit = ""
    if value.is_object():
        if "unit" in value.object():
            ref unit_item = value.object()["unit"]
            if unit_item.is_string():
                var s = unit_item.string()
                if not String(s.strip()).is_empty():
                    unit = s
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target = ""
        if not unit.is_empty():
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = _body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = _body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + _body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    var j = "{\"description\":" + write_string(description)
    j += ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
    return j
