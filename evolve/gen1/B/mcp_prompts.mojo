from mojo_anything.json import parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def list() raises -> String:
    return '{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.","arguments":[{"name":"path","description":"Repository root.","required":true},{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},{"name":"port_whole_app","title":"Port a whole app to Mojo","description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.","arguments":[{"name":"path","description":"Repository root.","required":true}]}]}'


def _body(markdown: String) -> String:
    if markdown.startswith("---\n"):
        var i = markdown.find("\n---\n", 4)
        if i >= 0:
            return String(String(markdown[byte = i + 5 : markdown.byte_length()]).strip())
    return String(markdown.strip())


def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var found = List[String]()
    for key in [String("path"), String("unit")]:
        var s = String()
        if args.is_object() and key in args.object():
            ref item = args.object()[key]
            if item.is_string() and String(item.string().strip()):
                s = item.string()
        found.append(s)
    if not found[0]:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        text = _body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + ("Port the unit `" + found[1] + "` of the repository at " + found[0] + " to Mojo with mojo-anything." if found[1] else "Port one unit of the repository at " + found[0] + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`.") + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = _body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + _body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + found[0] + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return '{"description":"' + description + '","messages":[{"role":"user","content":{"type":"text","text":' + write_string(text) + "}}]}"
