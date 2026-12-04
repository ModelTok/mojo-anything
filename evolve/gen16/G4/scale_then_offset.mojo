def scale_then_offset(s: Float64, o: Float64) -> ScaleOffset:
    return ScaleOffset(s=s, o=o)

@fieldwise_init
struct ScaleOffset(Copyable, Movable):
    var s: Float64
    var o: Float64

    def call(self, x: Float64) -> Float64:
        return x * self.s + self.o
