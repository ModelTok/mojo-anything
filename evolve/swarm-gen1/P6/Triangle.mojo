from std.math import sqrt

@fieldwise_init
struct Triangle(Copyable, Movable):
    ax: Float64
    ay: Float64
    bx: Float64
    by: Float64
    cx: Float64
    cy: Float64

    def area(self) -> Float64:
        var v = (self.bx - self.ax) * (self.cy - self.ay) - (self.cx - self.ax) * (self.by - self.ay)
        return (v if v
