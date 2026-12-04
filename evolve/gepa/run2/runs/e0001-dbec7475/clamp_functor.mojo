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
        if x < self.lo:
            return self.lo
        if x > self.hi:
            return self.hi
        return x

def make_clamp(lo: Int, hi: Int) -> Clamp:
    return Clamp(lo, hi)
