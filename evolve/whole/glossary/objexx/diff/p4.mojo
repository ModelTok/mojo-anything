struct L[T: Copyable & Defaultable & Deinitable](Copyable, Movable):
    var d: List[Self.T]
    var shift_: Int

    def __init__(out self):
        self.d = List[Self.T]()
        self.d.append(Self.T())
        self.d.append(Self.T())
        self.shift_ = 1

    def __getitem__(ref self, i: Int) -> ref[origin_of(self.d)] Self.T:
        return self.d[i - self.shift_]


def main():
    var l = L[Float64]()
    l[1] = 3.0
    l[2] += 1.0
    print(l[1], l[2])
    l[1] = l[2]
    for ref e in l.d:
        e = 2.0
