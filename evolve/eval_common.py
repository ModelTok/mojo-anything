import re


def pure(text):
    text = re.sub(r'^\s*(""".*?"""|\'\'\'.*?\'\'\')\s*$', "", text, flags=re.S | re.M)
    return [l for l in text.splitlines() if l.strip() and not l.strip().startswith("#")]


def tokens(lines):
    return round(len("\n".join(lines) + "\n") / 3.5)


def rust_pure(text):
    text = text.split("#[cfg(test)]")[0]
    return [l for l in text.splitlines() if l.strip() and not l.strip().startswith("//")]
