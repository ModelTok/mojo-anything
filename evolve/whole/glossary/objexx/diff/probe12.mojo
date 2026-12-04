from std.ffi import _Global


struct S(Copyable, Defaultable, Movable):
    var i: Int32

    def __init__(out self):
        self.i = 5


def _init_s() -> S:
    return S()


comptime G = _Global["objexx_probe_s", _init_s]


def get_i(s: S) -> Int32:
    return s.i


def apply[f: def(S) capturing[_] -> Int32](s: S) -> Int32:
    return f(s)


def bump() -> Int32:
    var p = G.get_or_create_ptr()
    p[].i += 1
    return p[].i


def main():
    print(bump(), bump())
    print(apply[get_i](S()))
