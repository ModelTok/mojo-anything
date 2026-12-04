from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def list() raises -> String:
    return '{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.","arguments":[{"name":"path","description":"Repository root.","required":true},{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},{"name":"port_whole_app","title":"Port a whole app to Mojo","description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.","arguments":[{"name":"path","description":"Repository root.","required":true}]}]}'

def body(markdown: String) -> String:
    var rest = markdown
    if rest.startswith("---\n"):
        rest = rest[byte=4:]
        var i = rest.find("\n---\n")
        if i >= 0:
            rest = rest[byte=i + 5:]
    return String(rest.strip())

def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path = ""
    var unit = ""
    if arguments.is_object():
        var d = arguments.object()
        if "path" in d:
            var p = d["path"]
            if p.is_string():
                var ps = p.string()
                if not String(ps.strip()).is_empty():
                    path = ps
        if "unit" in d:
            var u = d["unit"]
            if u.is_string():
                var us = u.string()
                if not String(us.strip()).is_empty():
                    unit = us
    if path.is_empty():
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target = ""
        if not unit.is_empty():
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
