comptime
var T = Int

@fieldwise_init
struct Pair[T: Copyable & Movable](Copyable, Movable):
    var first: T
    var second: T

    def smaller(self) -> T:
        if self.second < self.first:
            return self.second
        return self.first

    def swapped(self) -> Pair[T]:
        return Pair[T](self.second, self.first)
