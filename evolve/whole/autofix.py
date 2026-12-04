"""Compiler-guided deterministic repairs: free fixes for the commonest Mojo errors, applied before a
paid repair call. Each rule reads one error (body line, column, message) and edits that line.
Rules were mined from the error histogram of wave 1 and the store check (RESEARCH.md H3); the
same approach -- histogram, then a rule per mechanical class -- applies to any language pair.

fix(body, errors, fields_of, cpp) -> (new body, [rule names applied]); body is a list of lines, cpp the
original function, which says whether a local is a reference (an alias) or a value (a copy).
"""
import re

LITERALS = {"true": "True", "false": "False", "nullptr": "None", "NULL": "None"}


def _expr_end(s, i):
    """End index of the postfix expression starting at i (names, calls, subscripts, member access)."""
    depth, j = 0, i
    while j < len(s):
        c = s[j]
        if c in "([":
            depth += 1
        elif c in ")]":
            if depth == 0:
                break
            depth -= 1
        elif depth == 0 and not (c.isalnum() or c in "_.[]"):
            break
        j += 1
    return j


def _bracket_at(s, col):
    """(open, close) of the first `[...]` at or after col."""
    o = s.find("[", col)
    if o < 0:
        return None
    depth = 0
    for j in range(o, len(s)):
        if s[j] == "[":
            depth += 1
        elif s[j] == "]":
            depth -= 1
            if depth == 0:
                return o, j
    return None


def copy_fix(line, typ, cpp):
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


def fix_one(line, col, msg, fields_of, cpp=""):
    """The repaired line and the rule name, or (None, None)."""
    m = re.search(r"use of unknown declaration '(\w+)'", msg)
    if m and m.group(1) in LITERALS:
        return re.sub(rf"\b{m.group(1)}\b", LITERALS[m.group(1)], line), "literal"
    m = re.search(r"value of type '(.*)' cannot be implicitly copied", msg)
    if m:
        return copy_fix(line, m.group(1), cpp)
    if re.search(r"'ObjexxFCL__Optional\[.*' does not implement the '__isnot__'", msg):
        new = re.sub(r"\b(p_\w+) is not None\b", r"\1.present()", line)
        return (new, "present") if new != line else (None, None)
    m = re.search(r"'(?:Optional\[)?(OwnedPointer|ArcPointer|Pointer)\[.*' value has no attribute '(\w+)'", msg)
    if m:
        attr = m.group(2)
        k = line.find("." + attr, max(0, col - 2))
        if k < 0:
            k = line.find("." + attr)
        if k > 0 and attr != "value":
            return line[:k] + "[]" + line[k:], "deref"
    m = re.search(r"'(\w+)' value has no attribute '(\w+)'", msg)
    if m and fields_of:
        t, attr = m.groups()
        have = fields_of(t)
        if have and attr + "_" in have:
            return re.sub(rf"\.{attr}\b", f".{attr}_", line, count=1), "keyword field"
    if "no matching method in call to '__getitem__'" in msg:
        b = _bracket_at(line, max(0, col - 1))
        if b:
            o, c = b
            inner = line[o + 1:c]
            if "Int(" not in inner and "," not in inner and ":" not in inner and inner.strip():
                return line[:o + 1] + f"Int({inner})" + line[c:], "int index"
            if "," in inner and "Int(" not in inner:
                parts = [f"Int({p.strip()})" for p in inner.split(",")]
                return line[:o + 1] + ", ".join(parts) + line[c:], "int index"
    return None, None


def fix(body, errors, fields_of=None, cpp=""):
    """Applies at most one rule per body line; errors are (1-based body line, 1-based col, msg)."""
    out, applied, done = list(body), [], set()
    for ln, col, msg in errors:
        i = ln - 1
        if i < 0 or i >= len(out) or i in done:
            continue
        new, rule = fix_one(out[i], col, msg, fields_of, cpp)
        if new is not None and new != out[i]:
            out[i] = new
            applied.append(rule)
            done.add(i)
    return out, applied
