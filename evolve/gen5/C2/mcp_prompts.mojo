from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var out = markdown
    if out.startswith("---\n"):
        var rest = String(out[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            var tail = String(rest[byte=i + 5:])
            out = tail
        else:
            out = rest
    return String(out.strip())


def list() raises -> String:
    return (
        "{\"prompts\":["
        "{\"name\":\"port_unit\",\"title\":" + write_string("Port one unit to Mojo") +
        ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.") +
        ",\"arguments\":["
        "{\"name\":\"path\",\"description\":" + write_string("Repository root.") + ",\"required\":true},"
        "{\"name\":\"unit\",\"description\":" + write_string("Unit id from analyze; the best first port from `start_here` when omitted.") + ",\"required\":false}"
        "]},"
        "{\"name\":\"port_whole_app\",\"title\":" + write_string("Port a whole app to Mojo") +
        ",\"description\":" + write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.") +
        ",\"arguments\":["
        "{\"name\":\"path\",\"description\":" + write_string("Repository root.") + ",\"required\":true}"
        "]}"
        "]}"
    )


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)

    var path = String("")
    var unit = String("")
    if arguments.is_object():
        var obj = arguments.object().copy()
        if "path" in obj:
            ref path_item = obj["path"]
            if path_item.is_string():
                var path_value = String(path_item.string().strip())
                if path_value.byte_length() > 0:
                    path = path_value
        if "unit" in obj:
            ref unit_item = obj["unit"]
            if unit_item.is_string():
                var unit_value = String(unit_item.string().strip())
                if unit_value.byte_length() > 0:
                    unit = unit_value

    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")

    var description = String("")
    var text = String("")
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target = String("")
        if unit.byte_length() > 0:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = (
            body(skill_file_text("whole-app.md")) +
            "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" +
            body(skill_file_text("SKILL.md")) +
            "\n\n---\n\nFollow the guides above. Rewrite the app at " + path +
            " as a pure Mojo app with mojo-anything, keeping the original only as reference."
        )
    else:
        raise Error("unknown prompt `" + name + "`")

    return (
        "{\"description\":" + write_string(description) +
        ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
    )
