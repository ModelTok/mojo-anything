from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var text = markdown
    if text.startswith("---\n"):
        var rest = String(text[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            text = String(rest[byte=i + 5:])
    return String(text.strip())


def list() raises -> String:
    var out = "{\"prompts\":["
    out += "{\"name\":" + write_string("port_unit")
    out += ",\"title\":" + write_string("Port one unit to Mojo")
    out += ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.")
    out += ",\"arguments\":["
    out += "{\"name\":" + write_string("path")
    out += ",\"description\":" + write_string("Repository root.")
    out += ",\"required\":true}"
    out += ",{\"name\":" + write_string("unit")
    out += ",\"description\":" + write_string("Unit id from analyze; the best first port from `start_here` when omitted.")
    out += ",\"required\":false}"
    out += "]}"
    out += ",{\"name\":" + write_string("port_whole_app")
    out += ",\"title\":" + write_string("Port a whole app to Mojo")
    out += ",\"description\":" + write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.")
    out += ",\"arguments\":["
    out += "{\"name\":" + write_string("path")
    out += ",\"description\":" + write_string("Repository root.")
    out += ",\"required\":true}"
    out += "]}"
    out += "]}"
    return out


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path = ""
    if arguments.is_object():
        ref obj = arguments.object()
        if "path" in obj:
            ref item = obj["path"]
            if item.is_string():
                var candidate = String(item.string().strip())
                if candidate.byte_length() > 0:
                    path = candidate
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")

    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit = ""
        if arguments.is_object():
            ref obj = arguments.object()
            if "unit" in obj:
                ref item = obj["unit"]
                if item.is_string():
                    var candidate = String(item.string().strip())
                    if candidate.byte_length() > 0:
                        unit = candidate
        if unit.byte_length() > 0:
            text = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            text = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + text + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")

    var out = "{\"description\":" + write_string(description)
    out += ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
    return out
