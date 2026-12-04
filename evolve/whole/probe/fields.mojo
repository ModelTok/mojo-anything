# Probe: Mojo 1.2 forms the skeleton generator needs for C++ fields and functions.
from std.collections import Dict, Array


struct Node(Copyable, Movable):
    """A record pointing at another record of its own type (C++ `Node *next`)."""
    var value: Float64
    var next: Optional[Pointer[Node, MutUntrackedOrigin]]

    def __init__(out self):
        self.value = 0.0
        self.next = None


struct Holder(Copyable, Movable):
    var fixed: Array[Float64, 3]
    var names: List[String]
    var table: Dict[String, Int]
    var node: Node

    def __init__(out self):
        self.fixed = Array[Float64, 3](fill=0.0)
        self.names = List[String]()
        self.table = Dict[String, Int]()
        self.node = Node()


def area(w: Float64, h: Float64) raises -> Float64:
    raise Error("not ported: area~1")


def area(r: Float64) raises -> Float64:
    raise Error("not ported: area~2")


def main() raises:
    var h = Holder()
    h.fixed[1] = 2.5
    h.table["a"] = 1
    var n = Node()
    n.value = 7.0
    h.node.next = Pointer(to=n).unsafe_origin_cast[MutUntrackedOrigin]()
    print(h.fixed[1], h.table["a"], h.node.next.value()[].value)
