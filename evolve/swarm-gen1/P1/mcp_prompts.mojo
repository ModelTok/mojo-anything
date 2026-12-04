def list() raises -> String:
    return "{\"prompts\":[{\"name\":\"port_unit\",\"title\":\"Port one unit to Mojo\",\"description\":\"Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true},{\"name\":\"unit\",\"description\":\"Unit id from analyze; the best first port from `start_here` when omitted.\",\"required\":false}]},{\"name\":\"port_whole_app\",\"title\":\"Port a whole app to Mojo\",\"description\":\"Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift.\",\"arguments\":[{\"name\":\"path\",\"description\":\"Repository root.\",\"required\":true}]}]}"

def body(markdown: String) -> String:
    var text = markdown
    if text.startswith("---\n"):
        var rest = text[byte=4:]
        var i = rest.find("\n---\n")
        if i >= 0:
            text = rest[byte=i + 5:]
    return String(text.strip())

def get(name: String, arguments_json: String) raises -> String:
    var args = parse_json(arguments_json)
    if not args.is_object():
        raise Error("prompt `" + name + "` needs the `path` argument")
    var obj = args.object()
    if "path" not in obj:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var item = obj["path"]
    if not item.is_string():
        raise Error("prompt `" + name + "` needs the `path` argument")
    var path = String(item.string().strip())
    if not path:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var description = ""
    var text = ""
    if name == "port_unit":
        description = "Port one unit to Mojo"
        var target = ""
        if "unit" in obj:
            var unit_item = obj["unit"]
            if unit_item.is_string():
                var unit = String(unit_item.string().strip())
                if unit:
                    target = "Port the unit `" + unit + "` of the repository at " + path + " to Mojo with mojo-anything."
        if not target:
            target = "Port one unit
