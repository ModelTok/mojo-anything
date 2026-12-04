from emberjson import Value
from mojo_anything.json import parse_json
from mojo_anything.json_text import write_string
from mojo_anything.skill_files import skill_file_text


def _ws_len(b: Span[Byte, _], i: Int) -> Int:
    var n = len(b)
    if i < 0 or i >= n:
        return 0
    var c = b[i]
    if c == 32 or (c >= 9 and c <= 13):
        return 1
    if c == 0xC2 and i + 1 < n:
        var d = b[i + 1]
        if d == 0x85 or d == 0xA0:
            return 2
        return 0
    if i + 2 >= n:
        return 0
    var d = b[i + 1]
    var e = b[i + 2]
    if c == 0xE1 and d == 0x9A and e == 0x80:
        return 3
    if c == 0xE2 and d == 0x80:
        if (e >= 0x80 and e <= 0x8A) or e == 0xA8 or e == 0xA9 or e == 0xAF:
            return 3
        return 0
    if c == 0xE2 and d == 0x81 and e == 0x9F:
        return 3
    if c == 0xE3 and d == 0x80 and e == 0x80:
        return 3
    return 0


def _trim(s: String) -> String:
    var b = s.as_bytes()
    var start = 0
    var end = len(b)
    while start < end:
        var k = _ws_len(b, start)
        if k == 0:
            break
        start += k
    while end > start:
        var found = 0
        for k in range(1, 4):
            if end - k >= start and _ws_len(b, end - k) == k:
                found = k
                break
        if found == 0:
            break
        end -= found
    return String(s[byte=start:end])


def _body(markdown: String) -> String:
    if markdown.startswith("---\n"):
        var rest = String(markdown[byte=4:])
        var idx = rest.find("\n---\n")
        if idx >= 0:
            return _trim(String(rest[byte = idx + 5 :]))
    return _trim(markdown)


def _arg(arguments: Value, key: String) -> Optional[String]:
    if arguments.is_object() and key in arguments.object():
        try:
            ref v = arguments.object()[key]
            if v.is_string():
                var s = v.string()
                if _trim(s).byte_length() > 0:
                    return s
        except:
            pass
    return None


def _argument(name: String, description: String, required: Bool) -> String:
    return (
        '{"name":'
        + write_string(name)
        + ',"description":'
        + write_string(description)
        + ',"required":'
        + ("true" if required else "false")
        + "}"
    )


def list() raises -> String:
    var out = String('{"prompts":[')
    out += '{"name":' + write_string("port_unit")
    out += ',"title":' + write_string("Port one unit to Mojo")
    out += ',"description":' + write_string(
        "Port one unit of a repository to Mojo: analyze, bridge, record, port it in port.mojo, build, diff, shadow, gate."
    )
    out += ',"arguments":['
    out += _argument("path", "Repository root.", True)
    out += ","
    out += _argument(
        "unit",
        "Unit id from analyze; the best first port from `start_here` when omitted.",
        False,
    )
    out += "]},"
    out += '{"name":' + write_string("port_whole_app")
    out += ',"title":' + write_string("Port a whole app to Mojo")
    out += ',"description":' + write_string(
        "Rewrite a whole app (CLI, server or library) as a pure Mojo app: grill the decisions, record the app, put a Mojo front door in mojo/app, port every unit, lift."
    )
    out += ',"arguments":['
    out += _argument("path", "Repository root.", True)
    out += "]}"
    out += "]}"
    return out^


def get(name: String, arguments_json: String) raises -> String:
    var arguments = parse_json(arguments_json)
    var path_opt = _arg(arguments, "path")
    if not path_opt:
        raise Error("prompt `" + name + "` needs the `path` argument")
    var path = path_opt.value()
    var description: String
    var text: String
    if name == "port_unit":
        var target: String
        var unit = _arg(arguments, "unit")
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
                + " to Mojo with mojo-anything: run analyze on it first and take the best first port from `start_here`."
            )
        description = "Port one unit to Mojo"
        text = (
            _body(skill_file_text("SKILL.md"))
            + "\n\n---\n\nFollow the guide above. "
            + target
            + " Call the port done only when gate passes."
        )
    elif name == "port_whole_app":
        description = "Port a whole app to Mojo"
        text = (
            _body(skill_file_text("whole-app.md"))
            + "\n\n---\n\nEach unit goes through the per-unit loop:\n\n"
            + _body(skill_file_text("SKILL.md"))
            + "\n\n---\n\nFollow the guides above. Rewrite the app at "
            + path
            + " as a pure Mojo app with mojo-anything, keeping the original only as reference."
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
