from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

comptime SKILL = skill_file_text("SKILL.md")
comptime WHOLE_APP = skill_file_text("whole-app.md")

def list() raises -> String:
    return "{\"prompts\":[{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\",\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]},{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\",\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}]}"

def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path: String
    if arguments.is_object() and "path" in arguments.object():
        ref item = arguments.object()["path"]
        if item.is_string() and String(item.string().strip()).byte_length() > 0:
            path = String(item.string().strip())
        else:
            raise Error("prompt `" + name + "` needs the `path` argument")
    else:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description: String
    var text: String
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var unit: String = ""
        if arguments.is_object() and "unit" in arguments.object():
            ref item = arguments.object()["unit"]
            if item.is_string() and String(item.string().strip()).byte_length() > 0:
                unit = String(item.string().strip())
        var target: String
        if unit.byte_length() > 0:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(SKILL) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(WHOLE_APP) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(SKILL) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return "{\"description\":" + write_string(description) + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"

def body(markdown: String) -> String:
    if markdown.byte_length() >= 4 and String(markdown[byte=0:4]) == "---\n":
        var rest = String(markdown[byte=4:markdown.byte_length()])
        var marker = rest.find("\n---\n")
        if marker != -1:
            return String(String(rest[byte=marker + 5:rest.byte_length()]).strip())
    return String(markdown.strip())
