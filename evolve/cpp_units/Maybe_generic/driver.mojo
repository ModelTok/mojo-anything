from unit import Maybe


def main():
    var a = Maybe[DType.int32](True, 42)
    var b = Maybe[DType.int32](False, 0)
    print(1 if a.has() else 0)
    print(a.get_or(-1))
    print(1 if b.has() else 0)
    print(b.get_or(-1))
    var c = Maybe[DType.float64](True, 3.5)
    print(c.get_or(0.0))
