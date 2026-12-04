trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int:
        ...


struct DoubleR(IntFn, Copyable, Movable):
    def call(self, x: Int) -> Int:
        return 2 * x


def running_apply[F: IntFn](f: F, x: Int, n: Int):
    var cur = x
    for _ in range(n):
        cur = f.call(cur)
