struct S(Copyable, Movable):
    var v: Int

    @implicit
    def __init__(out self, v: Int):
        print("init", v)
        self.v = v

    def __assign__(mut self, v: Int):
        print("assign", v)
        self.v = v * 10


struct P(Copyable, Movable):
    var v: Int

    def __init__(out self, v: Int):
        self.v = v

    def __assign__(mut self, v: Int):
        print("P assign", v)
        self.v = v * 10


def main():
    var s = S(1)
    s = 2
    print(s.v)
    var p = P(1)
    p = 3
    print(p.v)
