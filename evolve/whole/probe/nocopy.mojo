# Probe: a struct holding an OwnedPointer, made Copyable with a copy constructor that aborts (C++
# cannot copy a type holding a unique_ptr), so it can be an ObjexxFCL array element.
from std.memory import OwnedPointer
from std.os import abort


struct Holder(Copyable, Defaultable, Movable):
    var p: Optional[OwnedPointer[Int]]
    var x: Float64

    def __init__(out self):
        self.p = None
        self.x = 1.5

    def __init__(out self, *, copy: Self):
        abort("C++ Holder cannot be copied: it holds a std::unique_ptr")


def main():
    var xs = List[Holder]()
    xs.append(Holder())
    xs[0].p = OwnedPointer(7)
    xs[0].x = 2.5
    var moved = xs^
    print(moved[0].p.value()[], moved[0].x, len(moved))
