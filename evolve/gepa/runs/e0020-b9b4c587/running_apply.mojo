from std.python import Python

trait IntFn(Copyable, Movable):
    def call(self, x: Int) -> Int:
        ...

struct DoubleR(IntFn, Copyable, Movable):
    def __init__(out self):
        pass

    def call(self, x: Int) -> Int:
        return x * 2

def running_apply[F: IntFn](f: F, x: Int, n: Int):
    var cur = x
    for _ in range(n):
        cur = f.call(cur)
        print(cur)
