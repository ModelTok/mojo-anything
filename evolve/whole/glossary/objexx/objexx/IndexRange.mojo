# IndexRange: Index Range Class (ObjexxFCL/IndexRange.hh, IndexRange.cc)
#
# Note:
#  Zero-size range is indicated by ( l - 1 == u ) and ( size == 0 )
#  Upper-unbounded range is indicated by ( l - 2 == u ) and ( size == npos )
#  Legal ranges have ( l - 2 <= u ) with l and u in their allowed ranges
#
# size_type (std::size_t) is UInt64; npos is UInt64.MAX (size_t(-1)).

from .Index import Index
from .Omit import Omit


struct IndexRange(ImplicitlyCopyable, Copyable, Defaultable, Movable, Equatable):
    # Static Data Member Definitions (IndexRange.cc)
    comptime npos: UInt64 = UInt64.MAX  # Unbounded "size"
    comptime l_min: Int = -2147483646  # Min lower index: -( int( unsigned( -1 ) / 2u ) - 1 )
    comptime u_max: Int = 2147483647  # Max upper index: int( unsigned( -1 ) / 2u )

    var l_: Int  # Lower index
    var u_: Int  # Upper index
    var size_: UInt64  # Size (npos iff unbounded)

    # Default Constructor
    def __init__(out self):
        self.l_ = 1
        self.u_ = 0
        self.size_ = 0

    # Upper Index Constructor
    @implicit
    def __init__(out self, u: Int):
        self.l_ = 1
        self.u_ = 0
        self.size_ = 0
        self.u_ = self._clean_u(u)
        self.size_ = _size_type(self.u_)
        debug_assert(self.legal())

    # Index Range Constructor
    def __init__(out self, l: Int, u: Int):
        self.l_ = l
        self.u_ = 0
        self.size_ = 0
        self.u_ = self._clean_u(u)
        self.size_ = self._computed_size()
        debug_assert(self.legal())

    # Initializer List of Integer Constructor
    @implicit
    def __init__(out self, lu: List[Int]):
        self.l_ = 1
        self.u_ = 0
        self.size_ = 0
        var n = len(lu)
        debug_assert(n <= 2)
        if n == 0:  # {}
            self.l_ = 1
            self.u_ = 0
        elif n == 1:  # {l}
            self.l_ = lu[0]
            self.u_ = self.l_ - 2  # Unbounded
        elif n == 2:  # {l,u}
            self.l_ = lu[0]
            self.u_ = self._clean_u(lu[1])
        self.size_ = self._computed_size()
        debug_assert(self.legal())

    # Initializer List of Index Constructor
    @implicit
    def __init__(out self, lu: List[Index]):
        self.l_ = 1
        self.u_ = 0
        self.size_ = 0
        var n = len(lu)
        debug_assert(n <= 2)
        if n == 0:  # {}
            self.l_ = 1
            self.u_ = 0
        elif n == 1:  # {l}
            self.l_ = Int(lu[0]) if lu[0].initialized() else 1
            self.u_ = self.l_ - 2  # Unbounded
        elif n == 2:  # {l,u}
            self.l_ = Int(lu[0]) if lu[0].initialized() else 1
            self.u_ = self._clean_u(Int(lu[1])) if lu[1].initialized() else self.l_ - 2  # Omit => Unbounded
        self.size_ = self._computed_size()
        debug_assert(self.legal())

    # Omit Constructor
    @implicit
    def __init__(out self, o: Omit):
        self.l_ = 1
        self.u_ = -1
        self.size_ = Self.npos

    # Lower Index + Omit Constructor
    def __init__(out self, l: Int, o: Omit):
        self.l_ = l
        self.u_ = l - 2
        self.size_ = Self.npos

    # Omit + Upper Index Constructor
    def __init__(out self, o: Omit, u: Int):
        self.l_ = u + 2
        self.u_ = u
        self.size_ = Self.npos
        debug_assert(self.legal())

    # Omit + Omit Constructor
    def __init__(out self, o1: Omit, o2: Omit):
        self.l_ = 1
        self.u_ = -1
        self.size_ = Self.npos

    # Assignment ////////////////////////////////////////////////////////////
    # Copy Assignment is Mojo's `=` (fields copied, as the C++ operator does).

    # Upper Index Assignment: operator =( int )
    def __assign__(mut self, u: Int):
        self.l_ = 1
        self.u_ = self._clean_u(u)
        self.size_ = _size_type(self.u_)
        debug_assert(self.legal())

    # Initializer List of int Assignment: operator =( std::initializer_list< U > )
    def __assign__(mut self, lu: List[Int]):
        var n = len(lu)
        debug_assert(n <= 2)
        if n == 0:  # {}
            self.l_ = 1
            self.u_ = 0
        elif n == 1:  # {l}
            self.l_ = lu[0]
            self.u_ = self.l_ - 2  # Unbounded
        elif n == 2:  # {l,u}
            self.l_ = lu[0]
            self.u_ = self._clean_u(lu[1])
        self.size_ = self._computed_size()
        debug_assert(self.legal())

    # Initializer List of Index Assignment
    def __assign__(mut self, lu: List[Index]):
        var n = len(lu)
        debug_assert(n <= 2)
        if n == 0:  # {}
            self.l_ = 1
            self.u_ = 0
        elif n == 1:  # {l}
            self.l_ = Int(lu[0]) if lu[0].initialized() else 1
            self.u_ = self.l_ - 2  # Unbounded
        elif n == 2:  # {l,u}
            self.l_ = Int(lu[0]) if lu[0].initialized() else 1
            self.u_ = self._clean_u(Int(lu[1])) if lu[1].initialized() else self.l_ - 2  # Omit => Unbounded
        self.size_ = self._computed_size()
        debug_assert(self.legal())

    # IndexRange Assignment
    def assign(mut self, I: IndexRange) -> ref[self] Self:
        self.l_ = I.l_
        self.u_ = I.u_
        self.size_ = I.size_
        debug_assert(self.legal())
        return self

    # Upper Index Assignment
    def assign(mut self, u: Int) -> ref[self] Self:
        self.l_ = 1
        self.u_ = self._clean_u(u)
        self.size_ = _size_type(self.u_)
        debug_assert(self.legal())
        return self

    # Index Range Assignment
    def assign(mut self, l: Int, u: Int) -> ref[self] Self:
        self.l_ = l
        self.u_ = self._clean_u(u)
        self.size_ = self._computed_size()
        debug_assert(self.legal())
        return self

    # Subscript /////////////////////////////////////////////////////////////

    # IndexRange( i ): Internal Index for i  (operator() -> a[i])
    def __getitem__(self, i: Int) -> Int:
        return self.l_ + (i - 1)

    # IndexRange[ i ]: Internal Index for Zero-Based i  (operator[] -> a[linear=i])
    def __getitem__(self, *, linear: Int) -> Int:
        return self.l_ + linear

    # Predicate /////////////////////////////////////////////////////////////

    # Legal?
    def legal(self) -> Bool:
        return (self.l_ >= Self.l_min) and (self.u_ <= Self.u_max) and (self.l_ - 2 <= self.u_)

    # Bounded?
    def bounded(self) -> Bool:
        return self.l_ - 1 <= self.u_

    # Unbounded?
    def unbounded(self) -> Bool:
        return self.l_ - 2 == self.u_

    # Empty?
    def empty(self) -> Bool:
        return self.l_ - 1 == self.u_

    # Non-Empty?
    def non_empty(self) -> Bool:
        return self.l_ <= self.u_

    # Bounded with Positive Size?
    def positive(self) -> Bool:
        return self.l_ <= self.u_

    # Contains an Index?
    def contains(self, i: Int) -> Bool:
        return (self.l_ <= i) and ((i <= self.u_) or (self.size_ == Self.npos))

    # Contains Two Indexes?
    def contains(self, i: Int, j: Int) -> Bool:
        return self.contains(i) and self.contains(j)

    # Inspector /////////////////////////////////////////////////////////////

    # Lower Index
    def l(self) -> Int:
        return self.l_

    # Upper Index
    def u(self) -> Int:
        return self.u_

    # Size
    def size(self) -> UInt64:
        return self.size_  # Unbounded => npos

    # Size
    def isize(self) -> Int:
        debug_assert(self.size_ != Self.npos)
        return Int(self.size_)

    # Offset of an Index
    def offset(self, i: Int) -> Int:
        return i - self.l_  # Doesn't check/require that IndexRange includes i

    # Last Index
    def last(self) -> Int:
        return self.l_ if self.l_ >= self.u_ else self.u_  # std::max( l_, u_ )

    # Next Index
    def next(self, i: Int) -> Int:
        return i + 1  # Doesn't check that this is a valid index

    # Modifier //////////////////////////////////////////////////////////////

    # Lower Index Set
    def l(mut self, l: Int) -> ref[self] Self:
        if self.l_ - 2 == self.u_:  # Unbounded range
            self.l_ = l
            self.u_ = self.l_ - 2  # Reset u_ to maintain unbounded state
        else:  # Bounded
            self.l_ = l
            self.size_ = self._computed_size()
            _ = self.clean()
        return self

    # Upper Index Set
    def u(mut self, u: Int) -> ref[self] Self:
        self.u_ = self._clean_u(u)
        self.size_ = self._computed_size()
        return self

    # Grow Upper
    def grow(mut self, n: Int = 1) -> ref[self] Self:
        debug_assert(n >= 0)
        debug_assert(self.u_ <= Self.u_max - n)
        debug_assert(self.u_ >= self.l_ - 1)
        self.u_ += n
        self.size_ = self._computed_size()
        return self

    # Shrink Upper
    def shrink(mut self, n: Int = 1) -> ref[self] Self:
        debug_assert(n >= 0)
        debug_assert(self.u_ >= self.l_ - 1)
        self.u_ = self._clean_u(self.u_ - n)
        self.size_ = self._computed_size()
        return self

    # Expand to Contain an Index
    def contain(mut self, i: Int) -> ref[self] Self:
        if self.l_ - 1 <= self.u_:  # Bounded
            if self.l_ > i:
                self.l_ = i
            if self.u_ < i:
                self.u_ = i
            self.size_ = self._computed_size()
        else:  # Unbounded
            if self.l_ > i:
                self.l_ = i
                self.u_ = self.l_ - 2  # Reset u_ to maintain unbounded state
        debug_assert(self.legal())
        return self

    # Clear
    def clear(mut self) -> ref[self] Self:
        self.l_ = 1
        self.u_ = 0
        self.size_ = 0
        return self

    # Clean
    def clean(mut self) -> ref[self] Self:
        if self.l_ > self.u_:
            self.l_ = 1
            self.u_ = 0
            self.size_ = 0
        return self

    # Swap
    def swap(mut self, mut I: IndexRange) -> ref[self] Self:
        var tl = self.l_
        var tu = self.u_
        var ts = self.size_
        self.l_ = I.l_
        self.u_ = I.u_
        self.size_ = I.size_
        I.l_ = tl
        I.u_ = tu
        I.size_ = ts
        return self

    # Methods (private) /////////////////////////////////////////////////////

    # Computed Size: std::max( u_ - l_ + 1, -1 ) converted to size_type
    def _computed_size(self) -> UInt64:
        var s = self.u_ - self.l_ + 1
        return _size_type(s if s > -1 else -1)

    # Clean Upper Index Value After Lower Index Set: std::max( u, l_ - 1 )
    def _clean_u(self, u: Int) -> Int:
        var lm1 = self.l_ - 1
        return lm1 if u < lm1 else u

    # Functions /////////////////////////////////////////////////////////////

    # IndexRange == IndexRange
    def __eq__(self, J: IndexRange) -> Bool:
        return (self.l() == J.l()) and (self.u() == J.u())

    # IndexRange != IndexRange
    def __ne__(self, J: IndexRange) -> Bool:
        return not (self == J)

    # IndexRange < IndexRange
    def __lt__(self, J: IndexRange) -> Bool:
        return self.positive() and J.positive() and (self.u() < J.l())

    # IndexRange <= IndexRange
    def __le__(self, J: IndexRange) -> Bool:
        return self.positive() and J.positive() and (self.u() <= J.l())

    # IndexRange > IndexRange
    def __gt__(self, J: IndexRange) -> Bool:
        return self.positive() and J.positive() and (self.l() > J.u())

    # IndexRange >= IndexRange
    def __ge__(self, J: IndexRange) -> Bool:
        return self.positive() and J.positive() and (self.l() >= J.u())


# int -> size_type conversion (modulo 2^64, as C++ converts)
def _size_type(i: Int) -> UInt64:
    return Int64(i).cast[DType.uint64]()


# Swap (swap is a Mojo built-in: trailing underscore)
def swap_(mut a: IndexRange, mut b: IndexRange):
    _ = a.swap(b)
