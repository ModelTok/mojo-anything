struct Triple[T: Copyable & Movable & Comparable](Copyable, Movable):
    var a: Self.T
    var b: Self.T
    var c: Self.T

    def __init__(out self, x: Self.T, y: Self.T, z: Self.T):
        self.a = x.copy()
        self.b = y.copy()
        self.c = z.copy()

    def mid(self) -> Self.T:
        var m = self.a.copy()
        if self.b < m:
            m = self.b.copy()
        if self.c < m:
            m = self.c.copy()
        return m^
