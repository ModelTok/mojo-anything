comptime T:
    comptime a: Int
    comptime b: Float64
    comptime c: String

@fieldwise_init
struct Pair[T: a | b | c](Copyable, Movable):
    var first: T
    var second: T

    def smaller(self) -> T:
        if T == a:
            return self.second if self.second < self.first else self.first
        if T == b:
            return self.second if self.second < self.first else self.first
        return self.second if self.second < self.first else self.first

    def swapped(self) -> Pair[T]:
        return Pair[T](self.second, self.first)
