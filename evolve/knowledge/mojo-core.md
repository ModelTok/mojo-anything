More Mojo 1.2 facts (older Mojo differs; follow these):
- `fn`, `let`, `inout` and `borrowed` are removed: use `def`, `var`, `mut`, and `out self` in `__init__`.
- `List`, `Dict`, `Optional` and `String` are built in: import nothing for them (there is no `collections` or `string` module to import). Maths: `from std.math import sqrt`.
- A struct used in a List or Optional is `struct Name(Copyable, Movable):`; `@fieldwise_init` above it gives the constructor that sets every field in order, or write `def __init__(out self, ...)`.
- Strings: `String(s[byte=a:b])` slices bytes and aborts if a or b falls inside a multi-byte character; compare single bytes with `s.as_bytes()[i]`; `s.split(";")` gives slices, wrap each in `String(...)`; `for c in s.codepoints(): String(c)` walks characters; `atol(s)` parses an Int and raises if it cannot.
- Optional: `return None` or return the value itself; test with `if not x:`; read with `x.value()`; take a struct out with `x.value().copy()`.
- A function that can raise says `raises`; catch with `try:` / `except:` (or `except e:`).
- Return a local List or Dict with `^` (`return out^`).
- `mojo build --Werror` refuses a variable assigned and never read: drop it, or assign to `_`.
