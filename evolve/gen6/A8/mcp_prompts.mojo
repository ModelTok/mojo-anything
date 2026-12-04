from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def body(markdown: String) -> String:
    if markdown.startswith("---\n"):
        var rest = String(markdown[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            return String(String(rest[byte = i + 5 :]).strip())
    return String(markdown.strip())

def list() raises -> String:
    return '{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.","arguments":[{"name":"path","description":"Repository root.","required":true},{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},{"name":"port_whole_app","title":"Port a whole app to Mojo","description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.","arguments":[{"name":"path","description":"Repository root.","required":true}]}]}'

def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var path = String()
    var unit = String()
    var rawpath = String()
    var rawunit = String()
    if args.is_object():
        if "path" in args.object():
            ref item = args.object()["path"]
            if item.is_string():
                rawpath = item.string()
        if "unit" in args.object():
            ref item2 = args.object()["unit"]
            if item2.is_string():
                rawunit = item2.string()
    if String(rawpath.strip()).byte_length() > 0:
        path = rawpath
    if String(rawunit.strip()).byte_length() > 0:
        unit = rawunit
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    if name == "port_unit":
        var target: String
        if unit.byte_length() > 0:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        description = "Port one unit to Mojo"
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return '{"description":' + write_string(description) + ',"messages":[{"role":"user","content":{"type":"text","text":' + write_string(text) + "}}]}"
