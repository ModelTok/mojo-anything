trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int:
        ...


@fieldwise_init
struct Clamp(IntFn, Copyable, Movable):
    var lo: Int
    var hi: Int

    def call(self, x: Int) -> Int:
        return self.lo if x < self.lo else (self.hi if x > self.hi else x)


def make_clamp(lo: Int, hi: Int) -> Clamp:
    return Clamp(lo, hi)
