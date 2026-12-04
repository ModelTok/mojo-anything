@fieldwise_init
struct Triple[T: Comparable & Copyable & Deinitable](Copyable, Movable):
    var a: Self.T
    var b: Self.T
    var c: Self.T

    def mid(self) -> Self.T:
        var m = self.a
        if self.b < m:
            m = self.b
        if self.c < m:
            m = self.c
        return m
