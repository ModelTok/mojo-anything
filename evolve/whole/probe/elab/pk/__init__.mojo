# Probe: does `mojo package` check calls into a generic struct, and does a reference from main
# elaborate them?
struct Box[T: Copyable & Movable](Copyable, Movable):
    var v: List[Self.T]

    def __init__(out self):
        self.v = List[Self.T]()

    def get(self, i: Int) -> Self.T:
        return self.v[i].copy()


struct Holder(Copyable, Movable):
    var b: Box[Float64]

    def __init__(out self):
        self.b = Box[Float64]()

    def bad_method(mut self) raises -> Float64:
        return self.b.get("x")


def bad(h: Holder) raises -> Float64:
    return h.b.get("not an int")
