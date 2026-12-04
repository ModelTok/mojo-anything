struct Mat2(Copyable, Movable):
    var a: Float64
    var b: Float64
    var c: Float64
    var d: Float64

    def __init__(out self, a: Float64, b: Float64, c: Float64, d: Float64):
        self.a = a
        self.b = b
        self.c = c
        self.d = d

    def __add__(self, o: Mat2) -> Mat2:
        return Mat2(self.a + o.a, self.b + o.b, self.c + o.c, self.d + o.d)

    def __mul__(self, o: Mat2) -> Mat2:
        return Mat2(
            self.a * o.a + self.b * o.c,
            self.a * o.b + self.b * o.d,
            self.c * o.a + self.d * o.c,
            self.c * o.b + self.d * o.d,
        )

    def det(self) -> Float64:
        return self.a * self.d - self.b * self.c
