struct A(Copyable, Movable):
    var v: List[Float64]

    def __init__(out self):
        self.v = [1.0, 2.0]

    def __getitem__(ref self, i: Int) -> ref[origin_of(self.v[0])] Float64:
        return self.v[i]

    def __setitem__(mut self, t: Float64):
        for i in range(len(self.v)):
            self.v[i] = t

    def __setitem__(mut self, a: A):
        self.v = a.v.copy()

    def __setitem__(mut self, l: List[Float64]):
        self.v = l.copy()

    def __iter__(ref self) -> type_of(self.v.__iter__()):
        return self.v.__iter__()


def main():
    var a = A()
    a[] = 3.0
    print(a.v[0], a.v[1])
    var b = A()
    b[] = a
    b[] = [5.0, 6.0, 7.0]
    print(len(b.v))
    for x in b:
        print(x)
