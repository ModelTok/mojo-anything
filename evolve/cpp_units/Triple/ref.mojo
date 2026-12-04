@fieldwise_init
struct Triple[T: Comparable & Copyable & Deinitable](Copyable, Movable):
    var a: Self.T
    var b: Self.T
    var c: Self.T

    def mid(self) -> Self.T:
        var m = self.a.copy()
        if self.b < m:
            m = self.b.copy()
        if self.c < m:
            m = self.c.copy()
        return m^
