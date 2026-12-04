def apply[F: def(mut Int) -> None]():
    var v = 3
    F(v)
    print("applied", v)


def main():
    var k = 10

    @__parameter
    def g(mut v: Int):
        v += k

    apply[g]()
    k = 20
    apply[g]()
