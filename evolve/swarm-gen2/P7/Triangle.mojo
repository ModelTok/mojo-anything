from math import sqrt

struct Triangle(Copyable, Movable):
    var ax: Float64
    var ay: Float64
    var bx: Float64
    var by: Float64
    var cx: Float64
    var cy: Float64

    def __init__(out self, ax_: Float64, ay_: Float64, bx_: Float64, by_: Float64, cx_: Float64, cy_: Float64):
        self.ax = ax_
        self.ay = ay_
        self.bx = bx_
        self.by = by_
        self.cx = cx_
        self.cy = cy_

    def area(self) -> Float64:
        var v = (self.bx - self.ax) * (self.cy - self.ay) - (self.cx - self.ax) * (self.by - self.ay)
        return (-v if v < 0.0 else v) * 0.5

    def perimeter(self) -> Float64:
        var d1 = sqrt((self.bx - self.ax) * (self.bx - self.ax) + (self.by - self.ay) * (self.by - self.ay))
        var d2 = sqrt((self.cx - self.bx) * (self.cx - self.bx) + (self.cy - self.by) * (self.cy - self.by))
        var d3 = sqrt((self.ax - self.cx) * (self.ax - self.cx) + (self.ay - self.cy) * (self.ay - self.cy))
        return d1 + d2 + d3
