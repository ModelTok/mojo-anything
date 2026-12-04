from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var rest = String(markdown)
    if rest.byte_length() >= 4 and String(rest[byte=0:4]) == "---\n":
        var tail = String(rest[byte=4:rest.byte_length()])
        var idx = tail.find("\n---\n")
        if idx >= 0:
            rest = String(tail[byte=idx + 5:tail.byte_length()])
        else:
            return String(markdown.strip())
    else:
        return String(markdown.strip())
    return String(rest.strip())


def list() raises -> String:
    var out = String('{"prompts":[')
    out += '{"name":"port_unit","title":"Port one unit to Mojo","description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.","arguments":['
    out += '{"name":"path","description":"Repository root.","required":true},'
    out += '{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},'
    out += '{"name":"port_whole_app","title":"Port a whole app to Mojo","description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.","arguments":['
    out += '{"name":"path","description":"Repository root.","required":true}]}]}'
    return out


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)

    var path = String("")
    var unit = String("")
    var has_path = False
    var has_unit = False
    if arguments.is_object():
        if "path" in arguments.object():
            var item = arguments.object()["path"].copy()
            if item.is_string():
                var s = item.string()
                if s.strip().byte_length() > 0:
                    path = s
                    has_path = True
        if "unit" in arguments.object():
            var item = arguments.object()["unit"].copy()
            if item.is_string():
                var s = item.string()
                if s.strip().byte_length() > 0:
                    unit = s
                    has_unit = True

    if not has_path:
        raise Error("prompt `" + name + "` needs the `path` argument")

    var description = String("")
    var text = String("")
    if name == "port_unit":
        var target = String("")
        if has_unit:
            target = (
                "Port the unit `" + unit + "` of the repository at " + path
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
            + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at "
            + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
        )
    else:
        raise Error("unknown prompt `" + name + "`")

    var out = String('{"description":') + write_string(description)
    out += ',"messages":[{"role":"user","content":{"type":"text","text":' + write_string(text) + "}}]}"
    return out
