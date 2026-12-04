from std.collections.optional import Optional as _StdOptional


struct D(Copyable, Movable):
    var v: List[Int]

    def __init__(out self, n: Int):
        self.v = List[Int](length=n, fill=7)

    def __del__(deinit self):
        print("del D")


struct Opt[T: Copyable & Movable, origin: MutOrigin = MutUntrackedOrigin](Copyable, Movable):
    var ptr_: _StdOptional[Pointer[Self.T, Self.origin]]

    def __init__(out self):
        self.ptr_ = None

    @implicit
    def __init__(out self: Opt[Self.T, origin_of(val)], mut val: Self.T):
        self.ptr_ = Pointer(to=val)

    def __call__(self) -> ref[Self.origin] Self.T:
        return self.ptr_.value()[]

    def present(self) -> Bool:
        return Bool(self.ptr_)


def f(o: Opt[D, _] = Opt[D]()):
    print("in f")
    if o.present():
        print(o().v[0])


comptime Opt_D = Opt[D]


def g(o: Opt_D = Opt_D()):
    print("in g")


def main():
    var d = D(3)
    f(d)
    f()
    var e = D(2)
    g(e)
    print("end")
