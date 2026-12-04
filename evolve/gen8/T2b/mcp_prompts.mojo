from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def list() raises -> String:
    return """{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.","arguments":[{"name":"path","description":"Repository root.","required":true},{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},{"name":"port_whole_app","title":"Port a whole app to Mojo","description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.","arguments":[{"name":"path","description":"Repository root.","required":true}]}]}"""


def body(markdown: String) -> String:
    var s = markdown
    if s.startswith("---\n"):
        var rest = String(s[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            s = String(rest[byte = i + 5 :])
    return String(s.strip())


def arg(v: Value, key: String) -> Optional[String]:
    if not v.is_object() or key not in v.object():
        return None
    ref item = v.object()[key]
    if not item.is_string():
        return None
    var s = item.string()
    if String(s.strip()).byte_length() == 0:
        return None
    return s


def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var p = arg(args, "path")
    if not p:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var path = p.value()
    var description: String
    var text: String
    if
