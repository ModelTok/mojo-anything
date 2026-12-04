# Probe: C++ `state.dataX->obj.method(state, ...)` in Mojo 1.2, where obj lives inside state.
from std.memory import OwnedPointer


struct Inner(Movable):
    var x: Int

    def __init__(out self):
        self.x = 1

    def f(mut self, mut s: Outer) -> Int:
        self.x += 1
        s.y += 10
        return self.x + s.y


struct Data(Movable):
    var inner: Inner

    def __init__(out self):
        self.inner = Inner()


struct Outer(Movable):
    var data: Optional[OwnedPointer[Data]]
    var y: Int
    var names: List[String]

    def __init__(out self):
        self.data = OwnedPointer(Data())
        self.y = 5
        self.names = ["a", "bb"]


def use(mut s: Outer) -> Int:
    # the object inside the state, reached through an untracked pointer so state can be passed mutably too
    var obj = Pointer(to=s.data.value()[].inner).unsafe_origin_cast[MutUntrackedOrigin]()
    return obj[].f(s)


def main():
    var s = Outer()
    print(use(s), s.y, s.data.value()[].inner.x)
    ref d = s.data.value()[]          # C++ auto &d = *state.dataX;
    d.inner.x = 42
    print(s.data.value()[].inner.x)
    var copy = s.names.copy()         # C++ std::vector copy
    copy.append("c")
    print(len(s.names), len(copy), s.names[1].byte_length())
    for ref n in s.names:              # modify elements in place
        n += "!"
    print(s.names[0])
