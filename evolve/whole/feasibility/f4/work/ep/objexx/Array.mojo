# Array: Array Abstract Base Class (ObjexxFCL/Array.hh)
#
# The abstract class template Array<T> becomes the trait ObjexxFCL__Array (the short name
# shadows Mojo's built-in Array). Mojo has no inheritance: its data members (owner_,
# capacity_, size_, mem_, data_, shift_) and its non-virtual methods are flattened into each
# concrete array struct (Array1D, Array2D, Array3D), protected methods with a leading `_`.
# The trait lists the public inspectors every array has, so generic code can take
# `A: ObjexxFCL__Array`. Member functions using T are on the structs (a trait here cannot
# name the element type).
#
# Not ported: operator>>( istream, Array ) and operator<<( ostream, Array ) (iostream
# formatting; EnergyPlus does not stream ObjexxFCL arrays), the protected proxy constructors
# (no class in this ObjexxFCL variant calls them), overlap( T const * b, T const * e ) with raw
# pointers.

from .BArray import BArray
from .IndexRange import IndexRange


trait ObjexxFCL__Array(BArray):
    # Owner?
    def owner(self) -> Bool:
        ...

    # Proxy?
    def proxy(self) -> Bool:
        ...

    # Active?
    def active(self) -> Bool:
        ...

    # Allocated
    def allocated(self) -> Bool:
        ...

    # Active Array Empty?
    def empty(self) -> Bool:
        ...

    # Active Array Size Bounded?
    def size_bounded(self) -> Bool:
        ...

    # Rank
    def rank(self) -> Int:
        ...

    # Data Size
    def capacity(self) -> UInt64:
        ...

    # Active Array Size
    def size(self) -> UInt64:
        ...

    # Active Array Size
    def isize(self) -> Int:
        ...

    # IndexRange of a Dimension
    def I(self, d: Int) -> IndexRange:
        ...

    # Lower Index of a Dimension
    def l(self, d: Int) -> Int:
        ...

    # Upper Index of a Dimension
    def u(self, d: Int) -> Int:
        ...

    # Size of a Dimension
    def size(self, d: Int) -> UInt64:
        ...

    # Size of a Dimension
    def isize(self, d: Int) -> Int:
        ...
