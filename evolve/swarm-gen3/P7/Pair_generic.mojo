struct Pair[T: Copyable & Movable](Copyable, Movable):
    var first: T
    var second: T

    def __init__(out self, a: T, b: T):
        self.first = a
        self.second = b

    def smaller(self) -> T:
        return self.second if self.second < self.first else self.first

    def swapped(self) -> Pair[T]:
        return Pair[T](self.second, self.first)
