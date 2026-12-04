trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int:
        ...
struct Clamp(IntFn, Copyable, Movable):
    var lo: Int
    var hi: Int
    def __init__(out self, lo: Int, hi: Int):
        self.lo = lo
        self.hi = hi
    def call(self, x: Int) -> Int:
        return self.lo if x < self.lo else (self.hi if x > self.hi else x)
def make_clamp(lo: Int, hi: Int) -> Clamp:
    return Clamp(lo, hi)
