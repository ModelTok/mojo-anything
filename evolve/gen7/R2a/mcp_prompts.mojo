from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var s = markdown
    if s.startswith("---\n"):
        var rest = String(s[byte=4:s.byte_length()])
        var idx = rest.find("\n---\n")
        if idx >= 0:
            s = String(rest[byte=idx + 5:rest.byte_length()])
    return String(s.strip())


def list() raises -> String:
    var port_unit = (
        "{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\","
        "\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\","
        "\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},"
        "{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]}"
    )
    var port_whole = (
        "{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\","
        "\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\","
        "\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}"
    )
    return "{\"prompts\":[" + port_unit + "," + port_whole + "]}"


def _arg(arguments_json: String, key: String) raises -> Optional[String]:
    var v = parse_json(arguments_json)
    if not v.is_object():
        return None
    if key not in v.object():
        return None
    ref item = v.object()[key]
    if not item.is_string():
        return None
    var s = item.string()
    if String(s.strip()).byte_length() == 0:
        return None
    return s


def get(name: String, arguments_json: String) raises -> String:
    var path_opt = _arg(arguments_json, "path")
    if not path_opt:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var path = path_opt.value()
    var description: String
    var text: String
    if name == "port_unit":
        var unit = _arg(arguments_json, "unit")
        var target: String
        if unit:
            target = (
                "Port the unit `" + unit.value() + "` of the repository at " + path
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
        + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":"
        + write_string(text) + "}}]}"
    )
