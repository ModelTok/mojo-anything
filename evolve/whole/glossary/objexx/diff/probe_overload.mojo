struct W[T: Copyable & Deinitable]:
    var k: Int

    @implicit
    def __init__(out self, ref val: Self.T):
        self.k = 1

    @implicit
    def __init__(out self, var val: Self.T):
        self.k = 2


struct V[T: Copyable & Deinitable]:
    var k: Int

    @implicit
    def __init__(out self, mut val: Self.T):
        self.k = 1

    @implicit
    def __init__(out self, var val: Self.T):
        self.k = 2


def main():
    var i: Int32 = 3
    var s = String("abc")
    print("W lvalue int", W[Int32](i).k, "rvalue", W[Int32](Int32(4)).k)
    print("W lvalue str", W[String](s).k, "rvalue", W[String](String("x")).k)
    print("V lvalue int", V[Int32](i).k, "rvalue", V[Int32](Int32(4)).k)
    print("V lvalue str", V[String](s).k, "rvalue", V[String](String("x")).k)
    print(i, s)
