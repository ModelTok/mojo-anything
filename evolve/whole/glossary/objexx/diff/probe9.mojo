trait Sized2:
    def size(self) -> Int:
        ...

    def size(self, d: Int) -> Int:
        ...


@fieldwise_init
struct IR(Copyable, Movable, ImplicitlyCopyable):
    var l_: Int
    var u_: Int

    @implicit
    def __init__(out self, u: Int):
        self.l_ = 1
        self.u_ = u

    @implicit
    def __init__(out self, lu: List[Int]):
        self.l_ = lu[0]
        self.u_ = lu[1]


struct A[T: Copyable & Defaultable & Deinitable](Copyable, Sized2):
    var v: List[Self.T]
    var n: Int

    def __init__(out self, I: IR, t: Self.T):
        self.v = List[Self.T]()
        self.n = I.u_ - I.l_ + 1
        for _ in range(self.n):
            self.v.append(t.copy())

    def __init__(out self, l: List[Self.T]):
        self.v = l.copy()
        self.n = len(l)

    def size(self) -> Int:
        return self.n

    def size(self, d: Int) -> Int:
        return self.n

    def __assign__(mut self, a: Self):
        print("copy-assign")
        self.v = a.v.copy()

    def __assign__(mut self, var a: Self, *, move: Bool = True):
        print("move-assign")
        self.v = a.v.copy()

    def __iter__(ref self) -> type_of(Span(self.v)[0:1].__iter__()):
        return Span(self.v)[0 : self.n - 1].__iter__()


def f[dt: DType](x: Scalar[dt]) -> Scalar[dt]:
    return x + 1


def total[S: Sized2](s: S) -> Int:
    return s.size() + s.size(1)


def main():
    var a = A[Int](IR(1, 5), 33)
    var b = A[Int]([1, 2, 3])
    print(a.size(), b.size(), total(a))
    a.__assign__(b)
    a.__assign__(b^)
    for x in a:
        print(x)
    var i: Int = 4
    print(f(i), f(Float64(1.5)))
    comptime assert Int == Scalar[DType.int], "Int is not Scalar"
