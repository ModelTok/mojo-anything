# Array3: 3D Array Abstract Base Class (ObjexxFCL/Array3.hh)
#
# Abstract class template -> trait; its data members (I1_..I3_, z1_..z3_) and methods are
# flattened into Array3D (the only concrete 3D array in this ObjexxFCL variant).
# Row-major: a(i1, i2, i3) is data_[ ( ( i1 * z2_ ) + i2 ) * z3_ + i3 - shift_ ].

from .Array import ObjexxFCL__Array
from .IndexRange import IndexRange


trait Array3(ObjexxFCL__Array):
    # Linear Index
    def index(self, i1: Int, i2: Int, i3: Int) -> UInt64:
        ...

    # Contains Indexed Element?
    def contains(self, i1: Int, i2: Int, i3: Int) -> Bool:
        ...

    def I1(self) -> IndexRange:
        ...

    def l1(self) -> Int:
        ...

    def u1(self) -> Int:
        ...

    def size1(self) -> UInt64:
        ...

    def isize1(self) -> Int:
        ...

    def I2(self) -> IndexRange:
        ...

    def l2(self) -> Int:
        ...

    def u2(self) -> Int:
        ...

    def size2(self) -> UInt64:
        ...

    def isize2(self) -> Int:
        ...

    def I3(self) -> IndexRange:
        ...

    def l3(self) -> Int:
        ...

    def u3(self) -> Int:
        ...

    def size3(self) -> UInt64:
        ...

    def isize3(self) -> Int:
        ...


# Conformable?
def conformable[A: Array3, B: Array3](a: A, b: B) -> Bool:
    return (a.size1() == b.size1()) and (a.size2() == b.size2()) and (a.size3() == b.size3())


# Equal Dimensions?
def equal_dimensions[A: Array3, B: Array3](a: A, b: B) -> Bool:
    return (a.I1() == b.I1()) and (a.I2() == b.I2()) and (a.I3() == b.I3())
