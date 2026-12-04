from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    if not markdown.startswith("---\n"):
        return String(markdown.strip())
    var rest = String(markdown[byte=4:])
    var i = rest.find("\n---\n")
    if i < 0:
        return String(markdown.strip())
    return String(rest[byte=i + 5 :].strip())


def list() raises -> String:
    return "{\"prompts\":[{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\",\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]},{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\",\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}]}"


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var key: String
    if name != "port_unit" and name != "port_whole_app":
        raise Error("unknown prompt `" + name + "`")
    if arguments.is_object() and "path" in arguments.object():
        ref path_item = arguments.object()["path"]
        if path_item.is_string() and String(path_item.string().strip()).byte_length() > 0:
            key = String(path_item.string())
        else:
            raise Error("prompt `" + name + "` needs the `path` argument")
    else:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit = Optional[String]()
        if arguments.is_object() and "unit" in arguments.object():
            ref unit_item = arguments.object()["unit"]
            if unit_item.is_string() and String(unit_item.string().strip()).byte_length() > 0:
                unit = String(unit_item.string())
        var target: String
        if unit:
            target = "Port the unit `" + unit.value() + "` of the repository at " + key + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + key + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    else:
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + key + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    return "{\"description\":" + write_string(description) + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
