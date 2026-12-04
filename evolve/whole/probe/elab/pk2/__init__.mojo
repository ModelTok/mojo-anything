# Probe: an error that only instantiation finds (List iteration of a non-Copyable element).
from std.memory import OwnedPointer


struct Holder(Movable):
    var xs: List[Optional[OwnedPointer[Int]]]

    def __init__(out self):
        self.xs = List[Optional[OwnedPointer[Int]]]()

    def count(mut self) raises -> Int:
        var n = 0
        for ref e in self.xs:
            if e:
                n += 1
        return n


def total(mut h: Holder) raises -> Int:
    var n = 0
    for ref e in h.xs:
        if e:
            n += 1
    return n
