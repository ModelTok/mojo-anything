from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var rest = markdown
    if rest.startswith("---\n"):
        rest = String(rest[byte=4:])
        var idx = rest.find("\n---\n")
        if idx != -1:
            return String(String(rest[byte=idx + 5:]).strip())
    return String(markdown.strip())


def list() raises -> String:
    var out = '{"prompts":['
    out += '{"name":"port_unit","title":"Port one unit to Mojo",'
    out += '"description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.",'
    out += '"arguments":['
    out += '{"name":"path","description":"Repository root.","required":true},'
    out += '{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}'
    out += ']},'
    out += '{"name":"port_whole_app","title":"Port a whole app to Mojo",'
    out += '"description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.",'
    out += '"arguments":['
    out += '{"name":"path","description":"Repository root.","required":true}'
    out += ']}'
    out += ']}'
    return out


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path = ""
    var unit = ""
    if arguments.is_object():
        if "path" in arguments.object():
            ref p = arguments.object()["path"]
            if p.is_string() and String(p.string().strip()).byte_length() > 0:
                path = p.string()
        if "unit" in arguments.object():
            ref u = arguments.object()["unit"]
            if u.is_string() and String(u.string().strip()).byte_length() > 0:
                unit = u.string()
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target: String
        if unit.byte_length() > 0:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return '{"description":' + write_string(description) + ',"messages":[{"role":"user","content":{"type":"text","text":' + write_string(text) + '}}]}'
