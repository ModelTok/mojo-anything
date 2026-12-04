@fieldwise_init
struct Pair[T: Comparable & Copyable & Deinitable](Copyable, Movable):
    var first: Self.T
    var second: Self.T

    def smaller(self) -> Self.T:
        if self.second < self.first:
            return self.second.copy()
        return self.first.copy()

    def swapped(self) -> Pair[Self.T]:
        return Pair[Self.T](self.second.copy(), self.first.copy())
