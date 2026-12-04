from mojo_anything.json import parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def body(markdown: String) -> String:
    var result = markdown
    if result.startswith("---\n"):
        var rest = String(result[byte=4:])
        var i = rest.find("\n---\n")
        if i >= 0:
            result = String(rest[byte=i + 5:])
    return String(result.strip())


def list() raises -> String:
    return "{\"prompts\":[" + "{\"name\":\"port_unit\",\"title\":" + write_string("Port one unit to Mojo") + ",\"description\":" + write_string("Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.") + ",\"arguments\":[" + "{\"name\":\"path\",\"description\":" + write_string("Repository root.") + ",\"required\":true}" + "," + "{\"name\":\"unit
