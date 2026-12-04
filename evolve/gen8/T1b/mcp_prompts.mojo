from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def body(markdown: String) -> String:
    var prefix = "---\n"
    if markdown.byte_length() >= prefix.byte_length() and String(markdown[byte=0:prefix.byte_length()]) == prefix:
        var rest = String(markdown[byte=prefix.byte_length():markdown.byte_length()])
        var sep = "\n---\n"
        var idx = rest.find(sep)
        if idx != -1:
            var b = String(rest[byte=idx + sep.byte_length():rest.byte_length()])
            return String(b.strip())
    return String(markdown.strip())

def arg(arguments: Value, key: String) -> String:
    if arguments.is_object():
        if key in arguments.object():
            ref item = arguments.object()[key]
            if item.is_string():
                var s = String(item.string().strip())
                if s.byte_length() > 0:
                    return String(item.string())
    return ""

def list() raises -> String:
    return """{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.","arguments":[{"name":"path","description":"Repository root.","required":true},{"name":"unit","description":"Unit id from analyze; the best first port from `start_here` when omitted.","required":false}]},{"name":"port_whole_app","title":"Port a whole app to Mojo","description":"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.","arguments":[{"name":"path","description":"Repository root.","required":true}]}]}"""

def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var path = arg(v, "path")
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    if name == "port_unit":
        var unit = arg(v, "unit")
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
    return "{\"description\":" + write_string(description) + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
