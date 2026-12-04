@fieldwise_init
struct Pair[T: Copyable & Deinitable](Copyable):
    var first: Self.T
    var second: Self.T

    def smaller(self) -> Self.T:
        if self.second < self.first:
            return self.second
        return self.first

    def swapped(self) -> Pair[Self.T]:
        return Pair[Self.T](self.second, self.first)
