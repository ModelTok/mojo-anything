from std.io import print

trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int:
        ...

@fieldwise_init
struct DoubleR(IntFn, Copyable, Movable):
    def call(self, x: Int) -> Int:
        return x * 2

def running_apply[F: IntFn](f: F, x: Int, n: Int):
    var cur = x
    for _ in range(n):
        cur = f.call(cur)
        print(cur)
