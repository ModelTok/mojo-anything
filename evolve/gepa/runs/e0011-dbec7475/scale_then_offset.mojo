trait FloatFn(Copyable, Movable):
    def call(self, x: Float64) -> Float64:
        ...


struct ScaleOffset(FloatFn, Copyable, Movable):
    var s: Float64
    var o: Float64

    def __init__(out self, s: Float64, o: Float64):
        self.s = s
        self.o = o

    def call(self, x: Float64) -> Float64:
        return x * self.s + self.o


def scale_then_offset(s: Float64, o: Float64) -> ScaleOffset:
    return ScaleOffset(s, o)
