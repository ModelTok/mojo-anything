@fieldwise_init
struct Clamp(Copyable, Movable):
    var lo: Int
    var hi: Int
    def call(self, x: Int) -> Int:
        return x < self.lo ? self.lo : (x > self.hi ? self.hi : x)

def make_clamp(lo: Int, hi: Int) -> Clamp:
    return Clamp(lo, hi)
