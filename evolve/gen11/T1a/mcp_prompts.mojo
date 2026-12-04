from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    if markdown.startswith("---\n"):
        var rest = String(markdown[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            return String(String(rest[byte=i + 5:]).strip())
    return String(String(markdown.strip()))


def arg(v: Value, key: String) raises -> Optional[String]:
    if v.is_object():
        var o = v.object()
        if key in o:
            ref item = o[key]
            if item.is_string():
                var s = item.string()
                if String(s.strip()).byte_length() > 0:
                    return s
    return None


def list() raises -> String:
    var s = "{\"prompts\":["
    s += "{\"name\":" + write_string("port_unit")
    s += ",\"title\":" + write_string("Port one unit to Mojo")
    s += ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.")
    s += ",\"arguments\":["
    s += "{\"name\":" + write_string("path")
    s += ",\"description\":" + write_string("Repository root.")
    s += ",\"required\":true}"
    s += ",{\"name\":" + write_string("unit")
    s += ",\"description\":" + write_string("Unit id from analyze; the best first port from `start_here` when omitted.")
    s += ",\"required\":false}]}"
    s += ",{\"name\":" + write_string("port_whole_app")
    s += ",\"title\":" + write_string("Port a whole app to Mojo")
    s += ",\"description\":" + write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.")
    s += ",\"arguments\":["
    s += "{\"name\":" + write_string("path")
    s += ",\"description\":" + write_string("Repository root.")
    s += ",\"required\":true}]}]}"
    return s


def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var path = arg(v, "path")
    if not path:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var p = path.value()
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit = arg(v, "unit")
        var target = ""
        if unit:
            target = "Port the unit `" + unit.value() + "` of the repository at " + p + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + p + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + p + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    var s = "{\"description\":" + write_string(description)
    s += ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
    return s
