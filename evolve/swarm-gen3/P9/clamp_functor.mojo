trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int:
        ...


struct Clamp(IntFn, Copyable, Movable):
    var lo: Int
    var hi: Int

    def call(self, x: Int) -> Int:
        if x < self.lo:
            return self.lo
        return self.hi if x > self.hi else x


def make_clamp(lo: Int, hi: Int) -> Clamp:
    return Clamp(lo, hi)
