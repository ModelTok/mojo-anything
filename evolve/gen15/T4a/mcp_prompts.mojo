from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var s = markdown
    if s.startswith("---\n"):
        s = String(s[byte=4:])
    var i = s.find("\n---\n")
    if i >= 0:
        s = String(s[byte=i + 5:])
    return String(s.strip())


def list() raises -> String:
    return "{\"prompts\":[{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\",\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]},{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\",\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}]}"


def get(name: String, arguments_json: String) raises -> String:
    var v = parse_json(arguments_json)
    var path = ""
    var unit = ""
    if v.is_object():
        var obj = v.object()
        if "path" in obj:
            ref item = obj["path"]
            if item.is_string():
                var p = item.string()
                if p.strip().byte_length() > 0:
                    path = p
        if "unit" in obj:
            ref item = obj["unit"]
            if item.is_string():
                var u = item.string()
                if u.strip().byte_length()
