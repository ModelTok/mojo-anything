from mojo_anything.json import Value, parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text

def list() raises -> String:
    return write_string(
        "{ \"prompts\": [ "
        "{ \"name\": \"port_unit\", \"title\": \"Port one unit to Mojo\", \"description\": \"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\", \"arguments\": [ { \"name\": \"path\", \"description\": \"Repository root.\", \"required\": true }, { \"name\": \"unit\", \"description\": \"unit id from analyze; the best first port from `start_here` when omitted.\", \"required\": false } ] } "
        ", { \"name\": \"port_whole_app\", \"title\": \"Port a whole app to Mojo\", \"description\": \"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\", \"arguments\": [ { \"name\": \"path\", \"description\": \"Repository root.\", \"required\": true } ] } ] }"
    )

def get(name: String, arguments_json: String) raises -> String:
    var a = parse_json(arguments_json)
    var path = ""
    if a.is_object():
        if name == "port_unit" or name == "port_whole_app":
            path = a.object()["path"].string()
    else:
        path = arguments_json
    var body = ""
    if name == "port_unit":
        var unit = ""
        if a.is_object():
            if a.object().contains("unit"):
                unit = a.object()["unit"].string()
        if unit == "":
            body = body + "Port one unit of the repository at " + path + " to Mojo with mojo-anything."
        else:
            body = body + "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
    elif name == "port_whole_app":
        body = body + "Rewrite the app at " + path + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
    else:
        raise Error("unknown prompt `" + name + "`")
    var text = ""
    if name == "port_unit":
        text = body + "\n\n---\n\nFollow the guide above. " + body + " Call the port done only when gate passes."
    elif name == "port_whole_app":
        text = body + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n" + body + "\n\n---\n\nFollow the guides above."
    return write_string(
        "{ \"description\": \"" + body + "\", \"messages\": [ { \"role\": \"user\", \"content\": { \"type\": \"text\", \"text\": \"" + text + "\" } } ] }"
    )
