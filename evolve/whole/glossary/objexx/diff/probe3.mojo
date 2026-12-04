from std.memory import alloc


struct Arr[T: Copyable & Defaultable & Deinitable](Copyable, Movable):
    var data_: Pointer[Self.T, MutAnyOrigin]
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
            (self.data_ + i).init_pointee_copy(copy.data_[unsafe_offset=i])

    def __deinit__(deinit self):
        for i in range(self.size_):
            (self.data_ + i).destroy_pointee()
        self.data_.free()

    def __call__(ref self, i: Int) -> ref[self] Self.T:
        return (self.data_ + (i - 1))[].unsafe_origin_cast[origin_of(self)]()

    def __getitem__(ref self, i: Int) -> ref[MutAnyOrigin] Self.T:
        return self.data_[unsafe_offset=i]


def main():
    var a = Arr[Float64](3)
    a[1] = 7.0
    print(a[1])
