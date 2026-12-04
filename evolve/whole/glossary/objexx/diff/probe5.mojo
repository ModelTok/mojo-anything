from std.ffi import external_call
from std.math import sqrt, ceil
from std.collections.optional import Optional as StdOptional


struct Opt[T: Copyable & Deinitable](Movable):
    var ptr_: StdOptional[Pointer[Self.T, MutUntrackedOrigin]]
    var box_: List[Self.T]
    var own_: Bool
    comptime npos: Int = -1

    def __init__(out self):
        self.ptr_ = None
        self.box_ = List[Self.T]()
        self.own_ = False

    def __init__(out self, mut val: Self.T):
        self.ptr_ = Pointer(to=val).unsafe_origin_cast[MutUntrackedOrigin]()
        self.box_ = List[Self.T]()
        self.own_ = False

    def __init__(out self, *, value: Self.T):
        self.box_ = List[Self.T]()
        self.box_.append(value.copy())
        self.ptr_ = Pointer(to=self.box_[0]).unsafe_origin_cast[MutUntrackedOrigin]()
        self.own_ = True

    def present(self) -> Bool:
        return Bool(self.ptr_)

    def __call__(self) -> ref[MutUntrackedOrigin] Self.T:
        return self.ptr_.value()[]

    def __assign__(self, val: Self.T):
        self.ptr_.value()[] = val.copy()


def f(x: Opt[Float64]):
    if x.present():
        x.__assign__(x() * 2.0)
        print("in f", x())


struct S[T: Copyable & Defaultable & Deinitable](Movable):
    var v: List[Self.T]

    def __init__(out self, n: Int):
        self.v = List[Self.T]()
        for _ in range(n):
            self.v.append(Self.T())

    def __init__[fxn: def(mut S[Self.T]) capturing[_] -> None](out self, n: Int):
        self = Self(n)
        fxn(self)


def main():
    var y = 2.5
    f(Opt[Float64](y))
    print(y)
    var o = Opt[Float64](value=7.0)
    var o2 = o^
    f(o2)
    f(Opt[Float64]())
    var nan = Float64(0) / Float64(0)
    var big = Float64(1e300)
    print(Int(big), Int(Int32(big)), Int(Int32(nan)), Int(nan), Int(Float64(-2.7)), Int(Float64(2.7)))
    print(external_call["fmod", Float64](Float64(7.5), Float64(-2.0)))
    var s = String("Hello")
    var b = s.as_bytes()
    print(b[0], len(b), s.byte_length())
    var c: Int8 = -61
    print(Int(c), Int(UInt8(c)))
    print(Float64(0.1) + Float64(0.2), Float32(0.1))
    print(Float64.MAX, Float64.MIN, Int.MAX)

    @__parameter
    def init(mut a: S[Float64]):
        a.v[0] = 5.0

    var t = S[Float64].__init__[init](2)
    print(t.v[0])
