struct Triple[T: Comparable & Copyable & Movable](Copyable, Movable):
    var a: Self.T
    var b: Self.T
    var c: Self.T

    def __init__(out self, a: Self.T, b: Self.T, c: Self.T):
        self.a = a
        self.b = b
        self.c = c

    def mid(self) -> Self.T:
        var m = self.a
        if self.b < m:
            m = self.b
        if self.c < m:
            m = self.c
        return m
