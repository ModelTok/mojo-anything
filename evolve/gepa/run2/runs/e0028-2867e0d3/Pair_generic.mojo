struct Pair[T: Copyable & Movable & Comparable](Copyable, Movable):
    var first: Self.T
    var second: Self.T

    def __init__(out self, a: Self.T, b: Self.T):
        self.first = a
        self.second = b

    def smaller(self) -> Self.T:
        return self.second if self.second < self.first else self.first

    def swapped(self) -> Pair[Self.T]:
        return Pair[Self.T](self.second, self.first)
