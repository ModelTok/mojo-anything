from std.math import sqrt


def add(a: Int32, b: Int32) -> Int32:
    return a + b


def wide(a: Int64, b: Int64) -> Int64:
    return a * b


def wrap(a: UInt32, b: UInt32) -> UInt32:
    return a - b


def count_bytes(s: String) -> UInt:
    return UInt(s.byte_length())


def half(x: Float32) -> Float32:
    return x / 2


def mean(xs: List[Float64]) -> Float64:
    var sum: Float64 = 0
    for i in range(len(xs)):
        sum += xs[i]
    if len(xs) == 0:
        return 0
    return sum / Float64(len(xs))


def evens(xs: List[Int32]) -> List[Int32]:
    var out = List[Int32]()
    for i in range(len(xs)):
        if xs[i] % 2 == 0:
            out.append(xs[i])
    return out^


def scale(xs: List[Float64], k: Float64) -> List[Float64]:
    var out = List[Float64]()
    for i in range(len(xs)):
        out.append(xs[i] * k)
    return out^


def is_upper(s: String) -> Bool:
    var b = s.as_bytes()
    for i in range(len(b)):
        if b[i] >= 97 and b[i] <= 122:
            return False
    return len(b) > 0


def shout(s: String) -> String:
    var b = s.as_bytes()
    var out = List[UInt8](capacity=len(b) + 1)
    for i in range(len(b)):
        var c = b[i]
        out.append(c - 32 if c >= 97 and c <= 122 else c)
    out.append(33)
    # SAFETY: the input's UTF-8 with ASCII letters changed and `!` added is UTF-8.
    return String(unsafe_from_utf8=Span(out))


def checked_sqrt(x: Float64) raises -> Float64:
    if x < 0:
        raise Error("std::domain_error: negative input")
    return sqrt(x)


def touch():
    pass


def join(xs: List[Int64], sep: String) -> String:
    var out = String()
    for i in range(len(xs)):
        if i > 0:
            out += sep
        out += String(xs[i])
    return out
