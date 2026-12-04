from mojo_anything.json import parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text
def list() raises -> String:
    return "{\"prompts\":[{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\",\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]},{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\",\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}]}"
def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    var path = ""
    if args.is_object() and "path" in args.object():
        ref item = args.object()["path"]
        if item.is_string() and String(item.string().strip()).byte_length() > 0:
            path = item.string()
    if path.byte_length() == 0:
        raise Error("prompt `" + name + "` needs the `path` argument")
    if name == "port_unit":
        var unit = ""
        if args.is_object() and "unit" in args.object():
            ref item = args.object()["unit"]
            if item.is_string() and String(item.string().strip()).byte_length() > 0:
                unit = item.string()
        var target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything." if unit.byte_length() > 0 else "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        var text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
        return "{\"description\":\"Port one unit to Mojo\",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
    if name == "port_whole_app":
        var text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
        return "{\"description\":\"Port a whole app to Mojo\",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
    raise Error("unknown prompt `" + name + "`")
def body(markdown: String) -> String:
    var s = markdown
    if s.byte_length() >= 4 and String(s[byte=0:4]) == "---\n":
        var rest = String(s[byte=4:s.byte_length()])
        var i = rest.find("\n---\n")
        if i >= 0:
            s = String(rest[byte=i + 5:rest.byte_length()])
    return String(s.strip())
