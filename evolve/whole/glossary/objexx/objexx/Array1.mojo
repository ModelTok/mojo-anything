# Array1: 1D Array Abstract Base Class (ObjexxFCL/Array1.hh)
#
# Abstract class template -> trait; its data member I_ and methods are flattened into
# Array1D (the only concrete 1D array in this ObjexxFCL variant).

from .Array import ObjexxFCL__Array
from .IndexRange import IndexRange


trait Array1(ObjexxFCL__Array):
    # Linear Index
    def index(self, i: Int) -> UInt64:
        ...

    # Contains Indexed Element?
    def contains(self, i: Int) -> Bool:
        ...

    # IndexRange
    def I(self) -> IndexRange:
        ...

    # Lower Index
    def l(self) -> Int:
        ...

    # Upper Index
    def u(self) -> Int:
        ...

    # IndexRange of Dimension 1
    def I1(self) -> IndexRange:
        ...

    # Lower Index of Dimension 1
    def l1(self) -> Int:
        ...

    # Upper Index of Dimension 1
    def u1(self) -> Int:
        ...

    # Size of Dimension 1
    def size1(self) -> UInt64:
        ...

    # Size of Dimension 1
    def isize1(self) -> Int:
        ...


# Conformable?  (a.conformable( b ): size_ == b.size())
def conformable[A: Array1, B: Array1](a: A, b: B) -> Bool:
    return a.size() == b.size()


# Equal Dimensions?  (a.equal_dimensions( b ): I_ == b.I_)
def equal_dimensions[A: Array1, B: Array1](a: A, b: B) -> Bool:
    return a.I() == b.I()
