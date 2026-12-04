from math import sqrt

@fieldwise_init
struct Triangle(Copyable, Movable):
    ax: Float64
    ay: Float64
    bx: Float64
    by: Float64
    cx: Float64
    cy: Float64

    fn area(self) -> Float64:
        var v = (self.bx - self.ax) * (self.cy - self.ay) - (self.cx - self.ax) * (self.by - self.ay)
        return (v if v >= 0.0 else -v) * 0.5

    fn perimeter(self) -> Float64:
        var d1 = sqrt((self.bx - self.ax) * (self.bx - self.ax) + (self.by - self.ay) * (self.by - self.ay))
        var d2 = sqrt((self.cx - self.bx) * (self.cx - self.bx) + (self.cy - self.by) * (self.cy - self.by))
        var d3 = sqrt((self.ax - self.cx) * (self.ax - self.cx) + (self.ay - self.cy) * (self.ay - self.cy))
        return d1 + d2 + d3
