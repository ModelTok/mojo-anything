from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def list() raises -> String:
    return '{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.","arguments":[{"name":"path","description":"Repository root.","required":true},{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},{"name":"port_whole_app","title":"Port a whole app to Mojo","description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.","arguments":[{"name":"path","description":"Repository root.","required":true}]}]}'


def _arg(a: Value, key: String) raises -> String:
    if a.is_object() and key in a.object() and a.object()[key].is_string():
        var s = String(a.object()[key].string().strip())
        if s.byte_length() > 0:
            return a.object()[key].string()
    return ""


def _body(md: String) -> String:
    var s = md
    if md.startswith("---\n"):
        var rest = String(md[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            s = String(rest[byte = i + 5 :])
    return String(s.strip())


def get(name: String, arguments_json: String) raises -> String:
    var a = parse_json(arguments_json)
    var path = _arg(a, "path")
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    var skill = _body(skill_file_text("SKILL.md"))
    if name == "port_unit":
        var unit = _arg(a, "unit")
        var target: String
        if unit.byte_length() > 0:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        description = "Port one unit to Mojo"
        text = skill + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = _body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + skill + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return '{"description":' + write_string(description) + ',"messages":[{"role":"user","content":{"type":"text","text":' + write_string(text) + "}}]}"
