from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def _body(markdown: String) -> String:
    if markdown.startswith("---\n"):
        var rest = String(markdown[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            return String(rest[byte = i + 5 :].strip())
    return String(markdown.strip())


def _arg(arguments: Value, key: String) raises -> Optional[String]:
    if not arguments.is_object():
        return None
    if key not in arguments.object():
        return None
    ref item = arguments.object()[key]
    if not item.is_string():
        return None
    var s = item.string()
    if String(s.strip()).byte_length() == 0:
        return None
    return s^


def list() raises -> String:
    var a_path = "{\"name\": \"path\", \"description\": \"Repository root.\", \"required\": true}"
    var a_unit = "{\"name\": \"unit\", \"description\": \"Unit id from analyze; the best first port from `start_here` when omitted.\", \"required\": false}"
    var p1 = "{\"name\": \"port_unit\", \"title\": \"Port one unit to Mojo\", \"description\": \"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\", \"arguments\": [" + a_path + ", " + a_unit + "]}"
    var p2 = "{\"name\": \"port_whole_app\", \"title\": \"Port a whole app to Mojo\", \"description\": \"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\", \"arguments\": [" + a_path + "]}"
    return "{\"prompts\": [" + p1 + ", " + p2 + "]}"


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path = _arg(arguments, "path")
    if not path:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var unit = _arg(arguments, "unit")
    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target: String
        if unit:
            target = "Port the unit `" + unit.value() + "` of the repository at " + path.value() + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path.value() + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = _body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = _body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + _body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path.value() + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return "{\"description\": " + write_string(description) + ", \"messages\": [{\"role\": \"user\", \"content\": {\"type\": \"text\", \"text\": " + write_string(text) + "}}]}"
