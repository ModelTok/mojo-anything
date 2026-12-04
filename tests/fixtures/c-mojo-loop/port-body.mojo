def is_null(s: Optional[Span[UInt8, ImmutAnyOrigin]]) -> Int32:
    return 1 if not s else 0


def fill_but_four(buf: Span[UInt8, MutAnyOrigin]):
    var i = 0
    while i + 4 < len(buf):
        buf[i] = 120
        i += 1


def skip_spaces(
    s: Optional[Span[UInt8, ImmutAnyOrigin]], mut end: Optional[Int]
) -> Int32:
    var n = 0
    var b = s.value()
    while n < len(b) and b[n] == 32:
        n += 1
    end = Optional(n)
    return Int32(n)


def add32(a: Int32, b: Int32) -> Int32:
    return a + b


def sub_u(a: UInt32, b: UInt32) -> UInt32:
    return a - b


def negative(c: Int8) -> Int32:
    return 1 if c < 0 else 0
