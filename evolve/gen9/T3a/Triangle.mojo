@fieldwise_init
struct Triangle(Copyable, Movable):
    var ax: Float64
    var ay: Float64
    var bx: Float64
    var by: Float64
    var cx: Float64
    var cy: Float64

    def area(self) -> Float64:
        var v = (self.bx - self.ax) * (self.cy - self.ay) - (self.cx - self.ax) * (self.by - self.ay)
        return (v if v >= 0.0 else -v) * 0.5

    def perimeter(self) -> Float64:
        var d1 = ((self.bx - self.ax) * (self.bx - self.ax) + (self.by - self.ay) * (self.by - self.ay)) ** 0.5
        var d2 = ((self.cx - self.bx) * (self.cx - self.bx) + (self.cy - self.by) * (self.cy - self.by)) ** 0.5
        var d3 = ((self.ax - self.cx) * (self.ax - self.cx) + (self.ay - self.cy) * (self.ay - self.cy)) ** 0.5
        return d1 + d2 + d3
