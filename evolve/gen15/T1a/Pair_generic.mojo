@fieldwise_init
struct Pair[T: Copyable & Movable](Copyable, Movable):
    var first: T
    var second: T
    def smaller(self) -> T:
        return self.second if self.second < self.first else self.first
    def swapped(self) -> Self:
        return Self(self.second, self.first)
