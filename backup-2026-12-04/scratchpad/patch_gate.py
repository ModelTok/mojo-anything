import os, shutil
W = os.path.expanduser("~/github/mojo-anything/evolve/whole/")


def sub(s, o, n):
    assert s.count(o) == 1, (s.count(o), o)
    return s.replace(o, n)


s = open(W + ".build/autofix.py.before-gate-1202").read()
s = sub(s, "fix(body, errors, fields_of) -> (new body, [rule names applied]); body is a list of lines.\n",
        "fix(body, errors, fields_of, cpp) -> (new body, [rule names applied]); body is a list of lines, cpp the\n"
        "original function, which says whether a local is a reference (an alias) or a value (a copy).\n")
s = sub(s, "def fix_one(line, col, msg, fields_of):", r'''def copy_fix(line, typ, cpp):
    """A line that copies a value Mojo does not copy implicitly: an alias or an explicit copy, as in the C++.
    A copy of what C++ holds by reference compiles and loses every write, so it must not be guessed."""
    m = re.match(r"^(\s*)var (\w+)\s*=\s*(.+?)\s*$", line)
    if m:
        pad, name, expr = m.groups()
        by_ref = re.search(rf"&\s*{name}\s*[=({{]", cpp)
        by_value = re.search(rf"[\w>]\s+{name}\s*[=({{;]", cpp)
        # a place in the state, self or a parameter: no call but `value()` and `Int(...)`
        place = re.match(r"(p_|self\b)", expr) and not re.search(r"\w\((?!\))", re.sub(r"\bInt\(", "(", expr))
        if place and (by_ref or not by_value):
            return f"{pad}ref {name} = {expr}", "ref"
        if by_ref:
            return None, None
    if re.match(r"(Optional\[)?(OwnedPointer|ArcPointer|Pointer)\[", typ):
        return None, None
    m = re.match(r"^(\s*(?:return\s+|[^=()]*?(?:\([^=]*?\)[^=()]*?)*\s*=(?!=)\s*))(.+?)\s*$", line)
    if m and not m.group(2).endswith((".copy()", "^")):
        return f"{m.group(1)}{m.group(2)}.copy()", "copy"
    return None, None


def fix_one(line, col, msg, fields_of, cpp=""):''')
a = s.index("    m = re.search(r\"value of type '.*' cannot be implicitly copied\", msg)")
b = s.index("    m = re.search(r\"'(?:Optional")
s = s[:a] + r'''    m = re.search(r"value of type '(.*)' cannot be implicitly copied", msg)
    if m:
        return copy_fix(line, m.group(1), cpp)
    if re.search(r"'ObjexxFCL__Optional\[.*' does not implement the '__isnot__'", msg):
        new = re.sub(r"\b(p_\w+) is not None\b", r"\1.present()", line)
        return (new, "present") if new != line else (None, None)
''' + s[b:]
s = sub(s, "def fix(body, errors, fields_of=None):", 'def fix(body, errors, fields_of=None, cpp=""):')
s = sub(s, "fix_one(out[i], col, msg, fields_of)\n        if", "fix_one(out[i], col, msg, fields_of, cpp)\n        if")

f = open(W + ".build/fill.py.before-gate-1202").read()
f = sub(f, "import anon  # noqa: E402\n", "import anon  # noqa: E402\nimport autofix  # noqa: E402\n")
f = sub(f, "those bodies go back to their stub and, with --repair, get their errors and another try.\n",
        "autofix.py's free rules repair what they can, the rest go back to their stub and, with --repair,\n"
        "get their errors and another try. A body with one mechanical form (`new (this) X();`) comes from\n"
        "`template`, and one that does nothing where the C++ does something is refused; --raw turns these off.\n")
f = sub(f, '''def lint(body, cpp):
    """Mistakes that compile: an index shifted by one that the C++ does not shift."""
''', r'''def cpp_body(cpp):
    """The C++ function's body without comments, unused-parameter casts and blanks; None without braces."""
    t = re.sub(r"//[^\n]*|/\*.*?\*/", "", cpp or "", flags=re.S)
    i, j = t.find("{"), t.rfind("}")
    return re.sub(r"\(\s*void\s*\)\s*\w+\s*;", "", t[i + 1:j]).strip() if 0 <= i < j else None


def template(fn, cpp):
    """The body of a function with one mechanical form, so no model is asked: `new (this) X();` in X."""
    m = re.fullmatch(r"new\s*\(\s*this\s*\)\s*(\w+)\s*\(\s*\)\s*;", cpp_body(cpp) or "")
    if m and fn["owner"] and fn["owner"].split("__")[-1] == m.group(1) and "mut self" in fn["decl"]:
        return [f"    self = {fn['owner']}()"]
    return None


def lint(body, cpp):
    """Mistakes that compile: no code where the C++ has some; an index shifted by one that the C++ does not shift."""
    code = [x for x in (l.split("#")[0].strip() for l in body) if x and not re.fullmatch(r'""".*"""', x)]
    if code in ([], ["pass"]) and cpp_body(cpp):
        return "lint: the body does nothing but the C++ does something. Translate it; never leave `pass` in its place."
''')
f = sub(f, "def check(text, prelude, work):", r'''def body_errors(log, text, span, body):
    """The errors inside one spliced body as autofix wants them: (body line, column without the splice's indent, message)."""
    lines, out = text.splitlines(), []
    for l in log.splitlines():
        m = re.match(r"^(.+?):(\d+):(\d+): error: (.*)$", l)
        if m and m.group(1).endswith("__init__.mojo") and span[0] < int(m.group(2)) <= span[1]:
            ln = int(m.group(2))
            i = ln - span[0]
            if i <= len(body):
                out.append((i, int(m.group(3)) - (len(lines[ln - 1]) - len(body[i - 1])), m.group(4)))
    return out


def check(text, prelude, work):''')
f = sub(f, '    ANON = "--anon" in a\n',
        '    ANON = "--anon" in a\n    raw = "--raw" in a  # the replies as they are: no template, no lint for an empty body, no autofix\n')
f = sub(f, "    todo = list(pick)\n    errors_of = {}\n", '''    errors_of, fixed = {}, {}
    templated = {} if raw else {k: t for k in pick if (t := template(idx["functions"][k], cpps[k]))}
    fills.update(templated)
    todo = [k for k in pick if k not in templated]
    fields = {st: {m for _, m, _, _ in fl} for st, fl in idx["fields"].items()}
''')
f = sub(f, "                if body is not None:\n                    fills[k] = body\n",
        "                if body is not None:\n                    fills[k] = body\n                    fixed.pop(k, None)\n")
f = sub(f, "            msg = lint(active[k], cpps[k])\n            if msg:\n",
        '            msg = lint(active[k], cpps[k])\n            if msg and not (raw and "does nothing" in msg):\n')
f = sub(f, '''            for k, e in hit.items():
                bad[k] = "\\n".join(e[:12])
                active.pop(k, None)
''', '''            for k, e in hit.items():
                # a free repair of this body, if a rule knows one; its next check decides whether it was right
                if not raw and len(fixed.get(k, [])) < 24:
                    new, rules = autofix.fix(active[k], body_errors(log, text, spans[k], active[k]), fields.get, cpps[k])
                    if rules:
                        active[k] = fills[k] = new
                        fixed.setdefault(k, []).extend(rules)
                        continue
                bad[k] = "\\n".join(e[:12])
                active.pop(k, None)
''')
f = sub(f, '"compiled": final_ok, "errors": errors_of,',
        '"compiled": final_ok, "errors": errors_of,\n'
        '               "bodies": {k: fills[k] for k in final_ok}, "templated": sorted(templated), "autofixed": fixed,')
f = sub(f, '    print(f"final: {len(final_ok)}', '''    if not raw:
        print(f"from templates {sum(k in templated for k in final_ok)}, compile after autofix {sum(k in fixed for k in final_ok)}")
    print(f"final: {len(final_ok)}''')
open(W + "autofix.py", "w").write(s)
open(W + "fill.py", "w").write(f)
print("patched")
