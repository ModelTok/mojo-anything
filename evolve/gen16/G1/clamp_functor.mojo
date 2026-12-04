def make_clamp(lo: Int, hi: Int) -> Clamp:
    return Clamp(lo, hi)

trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int

struct Clamp(IntFn, Copyable, Movable):
    var lo: Int
    var hi: Int
    def call(self, x: Int) -> Int:
        if x < self.lo:
            return self.lo
        if x > self.hi:
            return self.hi
        return x
