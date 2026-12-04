struct O[T: Copyable & Defaultable & Deinitable]:
    def __init__(out self, ref val: Self.T):
        print("ref")

    def __init__(out self, var val: Self.T, *, own: Bool = True):
        print("var")


def main():
    var x = 1.0
    _ = O[Float64](x)
    _ = O[Float64](1.0)
    _ = O[Float64](x^)
    var s = String("a")
    _ = O[String](s)
    _ = O[String](String("b"))
