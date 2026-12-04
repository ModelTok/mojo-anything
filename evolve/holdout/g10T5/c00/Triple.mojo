trait Ordered:
    def __lt__(self, other: Self) -> Bool

@fieldwise_init
struct Triple[T: Copyable & Deinitable & Ordered](Copyable):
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
