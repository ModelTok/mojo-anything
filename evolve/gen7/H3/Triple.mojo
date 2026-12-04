struct Triple[T: Copyable & Comparable & ImplicitlyDestructible](Copyable, Movable):
    var a: Self.T
    var b: Self.T
    var c: Self.T

    def __init__(out self, x: Self.T, y: Self.T, z: Self.T):
        self.a = x
        self.b = y
        self.c = z

    def mid(self) -> Self.T:
        var m = self.a
        if self.b < m:
            m = self.b
        if self.c < m:
            m = self.c
        return m
