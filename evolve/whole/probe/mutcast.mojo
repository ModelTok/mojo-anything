# Probe: a mutable untracked pointer to an element of a List reached through a read-only self.
struct S(Movable):
    var d: List[Float64]

    def __init__(out self):
        self.d = [1.0, 2.0]

    def data(self) -> Optional[Pointer[Float64, MutUntrackedOrigin]]:
        return Pointer(to=self.d[0]).unsafe_mut_cast[True]().unsafe_origin_cast[MutUntrackedOrigin]()


def main():
    var s = S()
    var p = s.data()
    p.value()[] = 5.0
    print(s.d[0])
