from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def q(s: String) -> String:
    return write_string(s)


def body(markdown: String) -> String:
    var text = markdown
    if text.startswith("---\n"):
        var rest = String(text[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            text = String(rest[byte=i + 5:])
    return String(text.strip())


def list() raises -> String:
    return (
        "{\"prompts\":["
        "{\"name\":" + q("port_unit") + ",\"title\":" + q("Port one unit to Mojo") +
        ",\"description\":" + q("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.") +
        ",\"arguments\":["
        "{\"name\":" + q("path") + ",\"description\":" + q("Repository root.") + ",\"required\":true},"
        "{\"name\":" + q("unit") + ",\"description\":" + q("Unit id from analyze; the best first port from `start_here` when omitted.") + ",\"required\":false}"
        "]},"
        "{\"name\":" + q("port_whole_app") + ",\"title\":" + q("Port a whole app to Mojo") +
        ",\"description\":" + q("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.") +
        ",\"arguments\":["
        "{\"name\":" + q("path") + ",\"description\":" + q("Repository root.") + ",\"required\":true}"
        "]}"
        "]}"
    )


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path = String("")
    if arguments.is_object():
        if "path" in arguments.object():
            ref item = arguments.object()["path"]
            if item.is_string():
                var candidate = item.string()
                if String(candidate.strip()).byte_length() > 0:
                    path = candidate
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")

    var description = String("")
    var text = String("")
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit = String("")
        if arguments.is_object():
            if "unit" in arguments.object():
                ref item = arguments.object()["unit"]
                if item.is_string():
                    var candidate = item.string()
                    if String(candidate.strip()).byte_length() > 0:
                        unit = candidate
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
        "{\"description\":" + q(description) +
        ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + q(text) + "}}]}"
    )
