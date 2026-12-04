from std.memory import alloc


struct Arr[T: Copyable & Defaultable & Deinitable](Copyable, Movable):
    var data_: UnsafePointer[Self.T, MutExternalOrigin]
    var size_: Int

    def __init__(out self, n: Int):
        self.data_ = alloc[Self.T](n)
        self.size_ = n
        for i in range(n):
            (self.data_ + i).init_pointee_move(Self.T())

    def __init__(out self, *, copy: Self):
        self.size_ = copy.size_
        self.data_ = alloc[Self.T](copy.size_)
        for i in range(copy.size_):
            (self.data_ + i).init_pointee_copy(copy.data_[i])

    def __del__(deinit self):
        for i in range(self.size_):
            (self.data_ + i).destroy_pointee()
        self.data_.free()

    def __call__(ref self, i: Int) -> ref[self] Self.T:
        return self.data_[i - 1]

    def __getitem__(ref self, i: Int) -> ref[self] Self.T:
        return self.data_[i]


struct L[T: Copyable & Defaultable & Deinitable](Copyable, Movable):
    var d: List[Self.T]

    def __init__(out self):
        self.d = List[Self.T]()
        self.d.append(Self.T())

    def __call__(ref self, i: Int) -> ref[self.d] Self.T:
        return self.d.unsafe_ptr()[i - 1]


def main():
    var a = Arr[Float64](3)
    a(1) = 2.5
    a[2] = 7.0
    var b = a.copy()
    b(1) = 9.0
    print(a(1), a[2], a(3), b(1))
    var s = Arr[String](2)
    s(1) = "hi"
    s(2) += "x"
    print(s(1), s(2))
    var l = L[Float64]()
    l(1) = 3.0
    print(l(1))
