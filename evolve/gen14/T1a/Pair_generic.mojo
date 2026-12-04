struct Pair[T: Copyable & Comparable & Deinitable](Copyable, Movable):
    var first: Self.T
    var second: Self.T

    @fieldwise_init
    def __init__(out self, first: Self.T, second: Self.T):
        self.first = first
        self.second = second

    def smaller(self) -> Self.T:
        return self.second if self.second < self.first else self.first

    def swapped(self) -> Pair[Self.T]:
        return Pair[Self.T](self.second, self.first)
