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
    return String(rest[byte = i + 5 :].strip())


def list() raises -> String:
    var out = String('{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":')
    out += write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.")
    out += ',"arguments":[{"name":"path","description":"Repository root.","required":true},{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},{"name":"port_whole_app","title":"Port a whole app to Mojo","description":'
    out += write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.")
    out += ',"arguments":[{"name":"path","description":"Repository root.","required":true}]}]}'
    return out


def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var path = String()
    var unit = String()
    var has_path = False
    var has_unit = False
    if args.is_object():
        var obj = args.object()
        if "path" in obj:
            var item = obj["path"]
            if item.is_string():
                var s = item.string()
                if s.strip().byte_length() > 0:
                    path = s
                    has_path = True
        if "unit" in obj:
            var item2 = obj["unit"]
            if item2.is_string():
                var s2 = item2.string()
                if s2.strip().byte_length() > 0:
                    unit = s2
                    has_unit = True
    _ = args
    if not has_path:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target: String
        if has_unit:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    var out = String('{"description":')
    out += write_string(description)
    out += ',"messages":[{"role":"user","content":{"type":"text","text":'
    out += write_string(text)
    out += "}}]}"
    return out
