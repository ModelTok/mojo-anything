from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var s = markdown
    if s.startswith("---\n"):
        var rest = String(s[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            s = String(rest[byte = i + 5 :])
    return String(s.strip())


def list() raises -> String:
    return (
        "{\"prompts\":[{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\","
        "\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\","
        "\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},"
        "{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]},"
        "{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\","
        "\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\","
        "\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}]}"
    )


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)

    var path = String()
    var unit = String()
    var has_path = False
    var has_unit = False
    if arguments.is_object():
        if "path" in arguments.object():
            var item = arguments.object()["path"].copy()
            if item.is_string() and String(item.string().strip()).byte_length() > 0:
                path = item.string()
                has_path = True
        if "unit" in arguments.object():
            var item = arguments.object()["unit"].copy()
            if item.is_string() and String(item.string().strip()).byte_length() > 0:
                unit = item.string()
                has_unit = True

    if not has_path:
        raise Error("prompt `" + name + "` needs the `path` argument")

    var description: String
    var text: String
    if name == "port_unit":
        var target: String
        if has_unit:
            target = (
                "Port the unit `" + unit + "` of the repository at " + path
                + " to Mojo with mojo-anything."
            )
        else:
            target = (
                "Port one unit of the repository at " + path
                + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
            )
        description = "Port one unit to Mojo"
        text = (
            body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target
            + " Call the port done only when gate passes."
        )
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = (
            body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n"
            + body(skill_file_text("SKILL.md"))
            + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path
            + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
        )
    else:
        raise Error("unknown prompt `" + name + "`")

    return (
        "{\"description\":" + write_string(description)
        + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text)
        + "}}]}"
    )
