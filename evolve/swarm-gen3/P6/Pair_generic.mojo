@fieldwise_init
struct Pair[T: Comparable & Copyable & Movable](Copyable, Movable):
    var first: T
    var second: T

    def smaller(self) -> T:
        return self.second if self.second < self.first else self.first

    def swapped(self) -> Pair[T]:
        return Pair[T](self.second, self.first)
