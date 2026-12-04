from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def body(markdown: String) -> String:
    var text = markdown
    if markdown.startswith("---\n"):
        var rest = String(markdown[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            text = String(rest[byte=i + 5:])
    return String(text.strip())

def list() raises -> String:
    return "{\"prompts\":[{\"name\":" + write_string("port_unit") + ",\"title\":" + write_string("Port one unit to Mojo") + ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.") + ",\"arguments\":[{\"name\":" + write_string("path") + ",\"description\":" + write_string("Repository root.") + ",\"required\":true},{\"name\":" + write_string("unit") + ",\"description\":" + write_string("Unit id from analyze; the best first port from `start_here` when omitted.") + ",\"required\":false}]},{\"name\":" + write_string("port_whole_app") + ",\"title\":" + write_string("Port a whole app to Mojo") + ",\"description\":" + write_string("Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.") + ",\"arguments\":[{\"name\":" + write_string("path") + ",\"description\":" + write_string("Repository root.") + ",\"required\":true}]}]}"

def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var path = ""
    var have_path = False
    var unit = ""
    var have_unit = False
    if v.is_object():
        if "path" in v.object():
            ref item = v.object()["path"]
            if item.is_string():
                var s = item.string()
                if String(s.strip()).byte_length() > 0:
                    path = s
                    have_path = True
        if "unit" in v.object():
            ref uitem = v.object()["unit"]
            if uitem.is_string():
                var us = uitem.string()
                if String(us.strip()).byte_length() > 0:
                    unit = us
                    have_unit = True
    if not have_path:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target = ""
        if have_unit:
            target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        else:
            target = "Port one unit of the repository at " + path + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
        text = body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guide above. " + target + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = body(skill_file_text("whole-app.md")) + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body(skill_file_text("SKILL.md")) + "\n\n---\n\nFollow the guides above. Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    return "{\"description\":" + write_string(description) + ",\"messages\":[{\"role\":\"user\",\"content\":{\"type\":\"text\",\"text\":" + write_string(text) + "}}]}"
