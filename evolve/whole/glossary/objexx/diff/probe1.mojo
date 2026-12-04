from std.math import sqrt, ceil


trait HasRank:
    def rank(self) -> Int:
        ...


struct Arr[T: Copyable & Defaultable & Deinitable](Copyable, Movable, HasRank):
    var data_: List[Self.T]
    var shift_: Int

    def __init__(out self, n: Int):
        self.data_ = List[Self.T]()
        for _ in range(n):
            self.data_.append(Self.T())
        self.shift_ = 1

    def rank(self) -> Int:
        return 1

    def __call__(ref self, i: Int) -> ref[self] Self.T:
        return self.data_[i - self.shift_]

    def __getitem__(ref self, i: Int) -> ref[self] Self.T:
        return self.data_[i]

    def __assign__(mut self, t: Self.T):
        for i in range(len(self.data_)):
            self.data_[i] = t.copy()


def strip(mut s: String) -> ref[s] String:
    s = String("x")
    return s


def total[A: HasRank](a: A) -> Int:
    return a.rank()


def vmin(a: Float64, b: Float64, c: Float64, d: Float64, *o: Float64) -> Float64:
    var n = len(o)
    return a if n == 0 else o[0]


def main():
    var a = Arr[Float64](3)
    a(1) = 2.5
    a[2] = 7.0
    print(a(1), a[2], a(3), total(a))
    a.__assign__(4.0)
    print(a(1))
    var s = String("abc")
    print(strip(s))
    var nan = Float64(0) / Float64(0)
    var big = Float64(1e300)
    print(Int(big), Int32(big), Int32(nan), Int(nan))
    print(ceil(Float64(1.2)))
    var u: UInt = 5
    print(u, vmin(1.0, 2.0, 3.0, 4.0, 9.0))
    var x: Int32 = 7
    print(x // 2, Int(-7) // 2)
    var sl = List[Int]()
    sl.append(3)
    print(len(sl))
