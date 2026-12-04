from mojo_anything.json import parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def list() raises -> String:
    return (
        '{"prompts":[{"name":"port_unit","title":"Port one unit to Mojo","description":'
        + write_string(
            "Port one unit of a repository to Mojo: analyze, bridge, record, port it in"
            " port.mojo, build, diff, shadow, gate."
        )
        + ',"arguments":[{"name":"path","description":"Repository root.","required":true},'
        + '{"name":"unit","description":'
        + write_string(
            "Unit id from analyze; the best first port from `start_here` when omitted."
        )
        + ',"required":false}]},{"name":"port_whole_app","title":"Port a whole app to'
        + ' Mojo","description":'
        + write_string(
            "Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the"
            " decisions, record the app, put a Mojo front door in mojo/app, port every"
            " unit, lift."
        )
        + ',"arguments":[{"name":"path","description":"Repository root.","required":true}]}]}'
    )


def _arg(arguments_json: String, key: String) raises -> Optional[String]:
    var v = parse_json(arguments_json)
    if v.is_object() and key in v.object():
        ref item = v.object()[key]
        if item.is_string():
            var s = item.string()
            if s.strip().byte_length() > 0:
                return s
    return None


def get(name: String, arguments_json: String) raises -> String:
    var path_arg = _arg(arguments_json, "path")
    if not path_arg:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var path = path_arg.value()
    var description: String
    var text: String
    if name == "port_unit":
        var target: String
        var unit = _arg(arguments_json, "unit")
        if unit:
            target = (
                "Port the unit `"
                + unit.value()
                + "` of the repository at "
                + path
                + " to Mojo with mojo-anything."
            )
        else:
            target = (
                "Port one unit of the repository at "
                + path
                + " to Mojo with mojo-anything: run analyze on it first and take the"
                " best first port from `start_here`."
            )
        description = "Port one unit to Mojo"
        text = (
            body(skill_file_text("SKILL.md"))
            + "\n\n---\n\nFollow the guide above. "
            + target
            + " Call the port done only when gate passes."
        )
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = (
            body(skill_file_text("whole-app.md"))
            + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n"
            + body(skill_file_text("SKILL.md"))
            + "\n\n---\n\nFollow the guides above. Rewrite the app at "
            + path
            + " as a pure Mojo app with mojo-anything, keeping the original only as"
            " reference."
        )
    else:
        raise Error("unknown prompt `" + name + "`")
    return (
        '{"description":'
        + write_string(description)
        + ',"messages":[{"role":"user","content":{"type":"text","text":'
        + write_string(text)
        + "}}]}"
    )


def body(markdown: String) -> String:
    if markdown.startswith("---\n"):
        var rest = String(markdown[byte=4:])
        var at = rest.find("\n---\n")
        if at >= 0:
            return String(String(rest[byte = at + 5 :]).strip())
    return String(markdown.strip())
