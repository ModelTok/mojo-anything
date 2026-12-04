struct Interval2(Copyable, Movable):
    var lo: Float64
    var hi: Float64

    def __init__(out self, a: Float64, b: Float64):
        self.lo = a
        self.hi = b

    def __add__(self, o: Interval2) -> Interval2:
        return Interval2(self.lo + o.lo, self.hi + o.hi)

    def __mul__(self, s: Float64) -> Interval2:
        return Interval2(self.lo * s, self.hi * s)

    def __eq__(self, o: Interval2) -> Bool:
        return self.lo == o.lo and self.hi == o.hi

    def width(self) -> Float64:
        return self.hi - self.lo

    def contains(self, x: Float64) -> Bool:
        return x >= self.lo and x <= self.hi

    def overlaps(self, o: Interval2) -> Bool:
        return self.lo <= o.hi and o.lo <= self.hi
