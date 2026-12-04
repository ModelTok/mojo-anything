# Array2: 2D Array Abstract Base Class (ObjexxFCL/Array2.hh)
#
# Abstract class template -> trait; its data members (I1_, I2_, z1_, z2_) and methods are
# flattened into Array2D (the only concrete 2D array in this ObjexxFCL variant).
# Storage is row-major, as in this ObjexxFCL "C" variant: a(i1, i2) is
# data_[ i1 * z2_ + i2 - shift_ ] (the last index varies fastest).

from .Array import ObjexxFCL__Array
from .IndexRange import IndexRange


trait Array2(ObjexxFCL__Array):
    # Linear Index
    def index(self, i1: Int, i2: Int) -> UInt64:
        ...

    # Contains Indexed Element?
    def contains(self, i1: Int, i2: Int) -> Bool:
        ...

    # Square?
    def square(self) -> Bool:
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

    # IndexRange of Dimension 2
    def I2(self) -> IndexRange:
        ...

    # Lower Index of Dimension 2
    def l2(self) -> Int:
        ...

    # Upper Index of Dimension 2
    def u2(self) -> Int:
        ...

    # Size of Dimension 2
    def size2(self) -> UInt64:
        ...

    # Size of Dimension 2
    def isize2(self) -> Int:
        ...


# Conformable?  (a.conformable( b ): z1_ == b.z1_ && z2_ == b.z2_)
def conformable[A: Array2, B: Array2](a: A, b: B) -> Bool:
    return (a.size1() == b.size1()) and (a.size2() == b.size2())


# Equal Dimensions?  (a.equal_dimensions( b ): I1_ == b.I1_ && I2_ == b.I2_)
def equal_dimensions[A: Array2, B: Array2](a: A, b: B) -> Bool:
    return (a.I1() == b.I1()) and (a.I2() == b.I2())
