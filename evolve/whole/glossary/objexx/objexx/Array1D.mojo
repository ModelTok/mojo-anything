# Array1D: 1D Array (ObjexxFCL/Array1D.hh, with Array< T > and Array1< T > flattened in)
#
# Mapping (see REPORT.md for the full list):
#  a( i )            -> a[i]            (Fortran-style index, honours the IndexRange)
#  a[ i ]            -> a[linear=i]     (zero-based linear subscript)
#  a = x             -> a.__assign__(x) (every operator= overload; a = std::move( b ) -> a.__assign__(b^))
#  Array1D( a )      -> a.copy()        (copy constructor: capacity becomes a.size())
#  {v1, v2, ...}     -> [v1, v2, ...]   (std::initializer_list -> List[T])
#  iterator / const_iterator positions -> Int offsets from begin() (0)
#  for ( auto & e : a ) -> for ref e in a  (begin()..end() as __iter__; rbegin()..rend() as __reversed__)
#  std::function< void( Array1D & ) > argument -> compile-time parameter
#      `[fxn: def(mut Array1D[T]) capturing[_] -> None]`;
#      a constructor taking one is called as Array1D[T].__init__[fxn](I)
#
# Storage: data_ is a List[T] whose length is capacity_ (the C++ raw block); elements
# [0, size_) are live, as in C++. sdata_ (data_ - shift_) is not stored: a[i] reads
# data_[i - shift_]. mem_ is "mem_ != nullptr" (an allocated block, even of size 0).

from std.sys import size_of
from std.collections.optional import Optional as _StdOptional
from .AlignedAllocator import AlignedAllocator
from .Array1 import Array1
from .BArray import npos as _npos, max_size as _max_size
from .IndexRange import IndexRange, _size_type
from .InitializerSentinel import InitializerSentinel
from .TypeTraits import (
    ElementType,
    TypeTraits,
    OBJEXXFCL_ARRAY_INIT,
    OBJEXXFCL_ARRAY_INIT_DEBUG,
    _cast,
    _is_arithmetic,
)


struct Array1D[T: ElementType](Array1, Copyable, Defaultable, Movable):
    comptime IR = IndexRange
    comptime Traits = TypeTraits[Self.T]
    comptime Aligned = AlignedAllocator[Self.T]
    comptime npos: UInt64 = _npos
    comptime max_size: UInt64 = _max_size

    # Data (Array< T >)
    var owner_: Bool  # Owner of data array?
    var capacity_: Int  # Size of data array
    var size_: Int  # Size of active array
    var mem_: Bool  # mem_ != nullptr (raw memory held)
    var data_: List[Self.T]  # Data array (length capacity_)
    var shift_: Int  # Array shift
    # Data (Array1< T >)
    var I_: IndexRange  # Index range

    # Creation ////////////////////////////////////////////////////////////////

    # Default Constructor
    def __init__(out self):
        self.owner_ = True
        self.capacity_ = 0
        self.size_ = 0
        self.mem_ = False
        self.data_ = List[Self.T]()
        self.shift_ = 0
        self.I_ = IndexRange()
        self.shift_ = 1  # For std::vector-like API

    # Copy Constructor
    def __init__(out self, *, copy: Self):
        self.owner_ = True
        self.capacity_ = Self._size_of(copy.size_)
        self.size_ = self.capacity_
        self.mem_ = copy.mem_
        self.data_ = Self.Aligned.allocate_zero(self.capacity_) if copy.mem_ else List[Self.T]()
        self.shift_ = copy.shift_
        self.I_ = copy.I_
        for i in range(self.size_):
            self.data_[i] = copy.data_[i].copy()

    # Copy Constructor Template (and Super Constructor Template: Array1< U > is Array1D[U])
    def __init__[U: ElementType, //](out self, a: Array1D[U]):
        self.owner_ = True
        self.capacity_ = Self._size_of(a.size_)
        self.size_ = self.capacity_
        self.mem_ = a.mem_
        self.data_ = Self.Aligned.allocate_zero(self.capacity_) if a.mem_ else List[Self.T]()
        self.shift_ = a.shift_
        self.I_ = a.I_
        for i in range(self.size_):
            self.data_[i] = _cast[Self.T, U](a.data_[i])

    # IndexRange Constructor
    @implicit
    def __init__(out self, I: IndexRange):
        # Array( size ): elements default-initialized
        self.owner_ = True
        self.capacity_ = Self._size_of(I)
        self.size_ = self.capacity_
        self.mem_ = True
        self.data_ = Self.Aligned.allocate_zero(self.capacity_)
        self.shift_ = 0
        self.I_ = I
        comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
            var fill = Self.Traits.initial_array_value()
            for i in range(self.size_):
                self.data_[i] = fill.copy()
        self._setup_real()

    # IndexRange + Initializer Value Constructor
    def __init__(out self, I: IndexRange, t: Self.T):
        self = Self(I, InitializerSentinel())
        self._initialize(t)

    # IndexRange + Initializer Function Constructor
    def __init__[fxn: def(mut Array1D[Self.T]) capturing[_] -> None](out self, I: IndexRange):
        self = Self(I, InitializerSentinel())
        self._initialize[fxn]()

    # IndexRange + Initializer List Constructor Template
    def __init__(out self, I: IndexRange, l: List[Self.T]):
        # Array1( I, l ): Super( l ), I_( I )
        self = Self._from_list(l)
        self.I_ = I
        debug_assert(Self._size_of(I) == len(l))
        self._setup_real()

    # IndexRange + Super Constructor Template
    def __init__[U: ElementType, //](out self, I: IndexRange, a: Array1D[U]):
        self = Self(I, InitializerSentinel())
        debug_assert(self.conformable(a))
        self._initialize(a)

    # Super + IndexRange Constructor Template
    def __init__[U: ElementType, //](out self, a: Array1D[U], I: IndexRange):
        self = Self(I, InitializerSentinel())
        debug_assert(self.conformable(a))
        self._initialize(a)

    # Initializer List of Values Constructor Template, and
    # Initializer List of Values or Index Range Constructor Template (U is int: T == Int32):
    #  a 2 item list of index-like elements is an index range, others are values.
    # A C++ list whose element type differs from T (Array1D< double >{ 1, 3 }) is converted by
    # the translator: two ints -> IndexRange( 1, 3 ), anything else -> List[T] of values.
    def __init__(out self, l: List[Self.T]):
        self = Self._from_list(l)
        self.I_ = IndexRange(len(l))
        comptime if Self.T == Int32:
            if len(l) == 2:  # Treat as an IndexRange
                self.I_ = IndexRange(Int(rebind[Int32](l[0])), Int(rebind[Int32](l[1])))
                self._reconstruct_by_size(Self._size_of(self.I_))
        self._setup_real()

    # std::array Constructor Template
    def __init__[s: Int](out self, a: Array[Self.T, s]):
        var l = List[Self.T](capacity=s)
        for i in range(s):
            l.append(a[i].copy())
        self = Self._from_list(l)
        self.I_ = IndexRange(s)
        self._setup_real()

    # IndexRange Raw Constructor (private)
    def __init__(out self, I: IndexRange, initialized: InitializerSentinel):
        # Array( size, InitializerSentinel ): elements left unconstructed
        self.owner_ = True
        self.capacity_ = Self._size_of(I)
        self.size_ = self.capacity_
        self.mem_ = True
        self.data_ = Self.Aligned.allocate_zero(self.capacity_)
        self.shift_ = 0
        self.I_ = I
        self._setup_real()

    # Array( std::initializer_list ) base constructor: shift_ 0, I_ default
    @staticmethod
    def _from_list(l: List[Self.T]) -> Self:
        var r = Self()
        r.shift_ = 0
        r.capacity_ = len(l)
        r.size_ = r.capacity_
        r.mem_ = True
        r.data_ = Self.Aligned.allocate_zero(r.capacity_)
        for i in range(r.size_):
            r.data_[i] = l[i].copy()
        return r^

    # Assignment: Array /////////////////////////////////////////////////////

    # Copy Assignment
    def __assign__(mut self, a: Self):
        if self.conformable(a) or (not self._size_real(a.I_)):
            self._base_assign(a)  # Base::operator =( a )
        else:
            self._initialize(a)  # Base::initialize( a )

    # Move Assignment
    def __assign__(mut self, var a: Self):
        if self.conformable(a):
            self._conformable_move(a)
        else:
            # Base::operator =( std::move( a ) )
            debug_assert(self.owner_ == a.owner_)
            self._destroy()
            self.capacity_ = a.capacity_
            self.size_ = a.size_
            self.mem_ = a.mem_
            self.data_ = a.data_^
            a.data_ = List[Self.T]()
            self.shift_ = a.shift_
            self.I_ = a.I_
        a._clear_move()

    # Super Assignment Template
    def __assign__[U: ElementType, //](mut self, a: Array1D[U]):
        if self.conformable(a) or (not self._size_real(a.I_)):
            debug_assert(self.size_ == a.size_)
            for i in range(self.size_):
                self.data_[i] = _cast[Self.T, U](a.data_[i])
        else:
            self._initialize(a)

    # Initializer List Assignment Template
    def __assign__(mut self, l: List[Self.T]):
        debug_assert(self.size_ == len(l))
        for i in range(len(l)):
            self.data_[i] = l[i].copy()

    # std::array Assignment Template
    def __assign__[s: Int](mut self, a: Array[Self.T, s]):
        debug_assert(self.size_ == s)
        for i in range(s):
            self.data_[i] = a[i].copy()

    # Assignment: Value /////////////////////////////////////////////////////

    # = Value
    def __assign__(mut self, t: Self.T):
        if self.mem_:
            for i in range(self.size_):
                self.data_[i] = t.copy()

    # Subscript /////////////////////////////////////////////////////////////

    # array( i )
    def __getitem__(ref self, i: Int) -> ref[self.data_] Self.T:
        debug_assert(self.contains(i))
        return self.data_.unsafe_ptr()[unsafe_offset=i - self.shift_]

    # array[ i ]: Linear Subscript
    def __getitem__(ref self, *, linear: Int) -> ref[self.data_] Self.T:
        debug_assert(linear < self.size_)
        return self.data_.unsafe_ptr()[unsafe_offset=linear]

    # Linear Index
    def index(self, i: Int) -> UInt64:
        return _size_type(i - self.shift_)

    # Predicate /////////////////////////////////////////////////////////////

    # Owner?
    def owner(self) -> Bool:
        return self.owner_

    # Proxy?
    def proxy(self) -> Bool:
        return not self.owner_

    # Active?
    def active(self) -> Bool:
        return self.mem_

    # Allocated
    def allocated(self) -> Bool:
        return self.mem_

    # Active Array Empty?
    def empty(self) -> Bool:
        return self.size_ == 0

    # Active Array Size Bounded?
    def size_bounded(self) -> Bool:
        return _size_type(self.size_) != Self.npos

    # Memory Can Overlap an Array?
    def overlap(self, a: Array1D[Self.T]) -> Bool:
        # Arrays own their List blocks: two distinct arrays never share memory
        if not self.mem_:
            return False
        if (not a.mem_) or a.size_ == 0 or self.size_ == 0:
            return False
        return Int(self.data_.unsafe_ptr()) == Int(a.data_.unsafe_ptr())

    # Contains Indexed Element?
    def contains(self, i: Int) -> Bool:
        return self.I_.contains(i)

    # Conformable?
    def conformable[U: ElementType, //](self, a: Array1D[U]) -> Bool:
        return self.size_ == a.size_

    # Equal Dimensions?
    def equal_dimensions[U: ElementType, //](self, a: Array1D[U]) -> Bool:
        return self.I_ == a.I_

    # Inspector /////////////////////////////////////////////////////////////

    # Rank
    def rank(self) -> Int:
        return 1

    # Data Size
    def capacity(self) -> UInt64:
        return _size_type(self.capacity_)

    # Active Array Size
    def size(self) -> UInt64:
        return _size_type(self.size_)

    # Active Array Size
    def isize(self) -> Int:
        return self.size_

    # IndexRange of a Dimension
    def I(self, d: Int) -> IndexRange:
        debug_assert(d == 1)
        return self.I_

    # Lower Index of a Dimension
    def l(self, d: Int) -> Int:
        debug_assert(d == 1)
        return self.l1()

    # Upper Index of a Dimension
    def u(self, d: Int) -> Int:
        debug_assert(d == 1)
        return self.u1()

    # Size of a Dimension
    def size(self, d: Int) -> UInt64:
        debug_assert(d == 1)
        return self.size1()

    # Size of a Dimension
    def isize(self, d: Int) -> Int:
        debug_assert(d == 1)
        return self.isize1()

    # IndexRange
    def I(self) -> IndexRange:
        return self.I_

    # Lower Index
    def l(self) -> Int:
        return self.I_.l()

    # Upper Index
    def u(self) -> Int:
        return self.I_.u()

    # IndexRange of Dimension 1
    def I1(self) -> IndexRange:
        return self.I_

    # Lower Index of Dimension 1
    def l1(self) -> Int:
        return self.I_.l()

    # Upper Index of Dimension 1
    def u1(self) -> Int:
        return self.I_.u()

    # Size of Dimension 1
    def size1(self) -> UInt64:
        return self.I_.size()

    # Size of Dimension 1
    def isize1(self) -> Int:
        return self.I_.isize()

    # Begin Iterator (offset)
    def begin(self) -> Int:
        return 0

    # End Iterator (offset)
    def end(self) -> Int:
        return self.size_ if self.mem_ else 0

    # Range-based for: begin() .. end()
    def __iter__(ref self) -> type_of(Span(self.data_)[0:0].__iter__()):
        return Span(self.data_)[0 : self.end()].__iter__()

    # Reverse iteration: rbegin() .. rend()
    def __reversed__(ref self) -> type_of(Span(self.data_)[0:0].__reversed__()):
        return Span(self.data_)[0 : self.end()].__reversed__()

    # Data Pointer (T * -> Optional pointer: None is nullptr)
    def data(self) -> _StdOptional[Pointer[Self.T, MutUntrackedOrigin]]:
        if not self.mem_ or self.capacity_ == 0:
            return None  # A zero-size block has no element to point at
        return Pointer(to=self.data_[0]).unsafe_mut_cast[True]().unsafe_origin_cast[MutUntrackedOrigin]()

    # Data Begin Pointer
    def data_beg(self) -> _StdOptional[Pointer[Self.T, MutUntrackedOrigin]]:
        return self.data()

    # Data End Pointer (last element)
    def data_end(self) -> _StdOptional[Pointer[Self.T, MutUntrackedOrigin]]:
        if self.mem_ and self.size_ > 0:
            return Pointer(to=self.data_[self.size_ - 1]).unsafe_mut_cast[True]().unsafe_origin_cast[MutUntrackedOrigin]()
        return None

    # Modifier //////////////////////////////////////////////////////////////

    # Clear
    def clear(mut self) -> ref[self] Self:
        # Array::clear
        if self.owner_:
            self._destroy()
        self.capacity_ = 0
        self.size_ = 0
        self.mem_ = False
        self.data_ = List[Self.T]()
        self.shift_ = 0
        # Array1::clear
        _ = self.I_.clear()
        self._shift_set(1)
        return self

    # Dimension by IndexRange
    def allocate(mut self, I: IndexRange) -> ref[self] Self:
        self._dimension_real(I)
        return self

    # Dimension by Array Template
    def allocate[U: ElementType, //](mut self, a: Array1D[U]) -> ref[self] Self:
        self._dimension_real(a.I_)
        return self

    # Deallocate
    def deallocate(mut self) -> ref[self] Self:
        _ = self.clear()
        return self

    # Dimension by IndexRange
    def dimension(mut self, I: IndexRange) -> ref[self] Self:
        self._dimension_real(I)
        return self

    # Dimension by IndexRange + Initializer Value
    def dimension(mut self, I: IndexRange, t: Self.T) -> ref[self] Self:
        self._dimension_real(I, t)
        return self

    # Dimension by IndexRange + Initializer Function
    def dimension[fxn: def(mut Array1D[Self.T]) capturing[_] -> None](mut self, I: IndexRange) -> ref[self] Self:
        self._dimension_real[fxn](I)
        return self

    # Dimension by Array Template
    def dimension[U: ElementType, //](mut self, a: Array1D[U]) -> ref[self] Self:
        self._dimension_real(a.I_)
        return self

    # Dimension by Array + Initializer Value Template
    def dimension[U: ElementType, //](mut self, a: Array1D[U], t: Self.T) -> ref[self] Self:
        self._dimension_real(a.I_, t)
        return self

    # Dimension by Array + Initializer Function Template
    def dimension[
        U: ElementType, //, fxn: def(mut Array1D[Self.T]) capturing[_] -> None
    ](mut self, a: Array1D[U]) -> ref[self] Self:
        self._dimension_real[fxn](a.I_)
        return self

    # Data-Preserving Redimension by IndexRange
    def redimension(mut self, I: IndexRange) -> ref[self] Self:
        if self.size_ == 0:  # No data
            return self.dimension(I)
        elif Int(I.size()) <= self.capacity_:  # Use existing capacity
            var new_size = Int(I.size())
            if new_size > self.size_:  # Initialize new tail elements
                for i in range(self.size_, new_size):
                    self.data_[i] = self._new_element()
            var off = self.I_.l() - I.l()
            if off > 0:  # Move elements up
                var offu = off
                var stop = min(self.size_, new_size - offu) if offu < new_size else 0
                self._move_or_copy_backward(0, stop, stop + off)
            elif off < 0:  # Move elements down
                var offu = -off
                var stop = min(self.size_, new_size + offu) if offu < self.size_ else 0
                if offu < stop:
                    self._move_or_copy(offu, stop, 0)
            # new_size < size_: removed tail elements destructed (no-op on the List slots)
            self.I_ = I
            self._shift_set(self.I_.l())
            self.size_ = new_size
            return self
        else:  # Allocate new space
            var o = Array1D[Self.T](I, InitializerSentinel())
            var l_ = self.l()
            var I_l_ = I.l()
            var l_max_ = max(l_, I_l_)
            var u_ = self.u()
            var I_u_ = I.u()
            var u_min_ = min(u_, I_u_)
            if I_l_ < l_:  # Initialize new lower elements
                for i in range(I_l_, min(l_ - 1, I_u_) + 1):
                    o[i] = self._new_element()
            if l_max_ <= u_min_:  # Ranges overlap
                for i in range(l_max_, u_min_ + 1):
                    o[i] = Self._move_if(self[i])
            if u_ < I_u_:  # Initialize new upper elements
                for i in range(max(u_ + 1, I_l_), I_u_ + 1):
                    o[i] = self._new_element()
            self._swap1(o)
            return self

    # Data-Preserving Redimension by IndexRange + Fill Value
    def redimension(mut self, I: IndexRange, t: Self.T) -> ref[self] Self:
        if self.size_ == 0:  # No data
            return self.dimension(I, t)
        elif Int(I.size()) <= self.capacity_:  # Use existing capacity
            var new_size = Int(I.size())
            if new_size > self.size_:  # Initialize new tail elements
                for i in range(self.size_, new_size):
                    self.data_[i] = t.copy()
            var off = self.I_.l() - I.l()
            if off > 0:  # Move elements up
                var offu = off
                var stop = min(self.size_, new_size - offu) if offu < new_size else 0
                self._move_or_copy_backward(0, stop, stop + off)
                for i in range(min(offu, min(self.size_, new_size))):
                    self.data_[i] = t.copy()
            elif off < 0:  # Move elements down
                var offu = -off
                var stop = min(self.size_, new_size + offu) if offu < self.size_ else 0
                if offu < stop:
                    self._move_or_copy(offu, stop, 0)
                    for i in range(stop - offu, min(self.size_, new_size)):
                        self.data_[i] = t.copy()
                else:
                    for i in range(min(self.size_, new_size)):
                        self.data_[i] = t.copy()
            self.I_ = I
            self._shift_set(self.I_.l())
            self.size_ = new_size
            return self
        else:  # Allocate new space
            var o = Array1D[Self.T](I, InitializerSentinel())
            var l_ = self.l()
            var I_l_ = I.l()
            var l_max_ = max(l_, I_l_)
            var u_ = self.u()
            var I_u_ = I.u()
            var u_min_ = min(u_, I_u_)
            if I_l_ < l_:  # Fill new lower elements
                for i in range(I_l_, min(l_ - 1, I_u_) + 1):
                    o[i] = t.copy()
            if l_max_ <= u_min_:  # Ranges overlap
                for i in range(l_max_, u_min_ + 1):
                    o[i] = Self._move_if(self[i])
            if u_ < I_u_:  # Fill new upper elements
                for i in range(max(u_ + 1, I_l_), I_u_ + 1):
                    o[i] = t.copy()
            self._swap1(o)
            return self

    # Data-Preserving Redimension by Array Template
    def redimension[U: ElementType, //](mut self, a: Array1D[U]) -> ref[self] Self:
        return self.redimension(a.I_)

    # Data-Preserving Redimension by Array + Fill Value Template
    def redimension[U: ElementType, //](mut self, a: Array1D[U], t: Self.T) -> ref[self] Self:
        return self.redimension(a.I_, t)

    # Swap
    def swap(mut self, mut v: Array1D[Self.T]) -> ref[self] Self:
        self._swap1(v)
        return self

    # std::vector-like API //////////////////////////////////////////////////

    # First Value
    def front(ref self) -> ref[self.data_] Self.T:
        debug_assert(self.size_ > 0)
        return self.data_.unsafe_ptr()[unsafe_offset=0]

    # Last Value
    def back(ref self) -> ref[self.data_] Self.T:
        debug_assert(self.size_ > 0)
        return self.data_.unsafe_ptr()[unsafe_offset=self.size_ - 1]

    # Append Value by Copy / by Move (T const & and T && overloads: one `var` parameter)
    def push_back(mut self, var t: Self.T) -> ref[self] Self:
        _ = self.I_.grow()
        self._do_push_back_move(t^)
        return self

    # Insert Value by Copy: pos and the result are offsets from begin()
    def insert(mut self, pos: Int, t: Self.T) -> Int:
        _ = self.I_.grow()
        return self._do_insert_copy(pos, t)

    # Append Value Constructed in Place: emplace_back( args... ) -> emplace_back( T( args... ) )
    def emplace_back(mut self, var t: Self.T) -> ref[self] Self:
        _ = self.I_.grow()
        self._do_emplace_back(t^)
        return self

    # Erase Iterator: pos and the result are offsets from begin()
    def erase(mut self, pos: Int) -> Int:
        _ = self.I_.shrink()
        return self._do_erase(pos)

    # Reserve Capacity
    def reserve(mut self, n: UInt64) -> ref[self] Self:
        self._reserve_capacity(Int(n))
        return self

    # Functions (protected) /////////////////////////////////////////////////

    # Dimension by IndexRange
    def _dimension_assign(mut self, I: IndexRange) -> Bool:
        return self._size_real(I)

    # Initialize to Default State
    def _initialize(mut self):
        comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
            var fill = Self.Traits.initial_array_value()
            for i in range(self.size_):
                self.data_[i] = fill.copy()
        else:
            for i in range(self.size_):
                self.data_[i] = Self.T()

    # Initialize by Function
    def _initialize[fxn: def(mut Array1D[Self.T]) capturing[_] -> None](mut self):
        self._initialize()
        fxn(self)

    # Assignment to Default State
    def _assign(mut self):
        comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
            var fill = Self.Traits.initial_array_value()
            for i in range(self.size_):
                self.data_[i] = fill.copy()

    # Clear on Move (Array1::clear_move)
    def _clear_move(mut self):
        _ = self.I_.clear()
        self._shift_set(1)

    # Swap (Array1::swap1)
    def _swap1(mut self, mut v: Array1D[Self.T]):
        self._swapB(v)
        _ = self.I_.swap(v.I_)

    # Functions (private) ///////////////////////////////////////////////////

    # Set Up for IndexRange Constructor
    def _setup_real(mut self):
        self._shift_set(self.I_.l())

    # Size by IndexRange
    def _size_real(mut self, I: IndexRange) -> Bool:
        _ = self.I_.assign(I)
        self._shift_only_set(self.I_.l())
        return self._resize(Self._size_of(self.I_))

    # Dimension by IndexRange
    def _dimension_real(mut self, I: IndexRange):
        if self._size_real(I):
            self._initialize()
        else:
            comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
                self._assign()

    # Dimension by IndexRange + Initializer Value
    def _dimension_real(mut self, I: IndexRange, t: Self.T):
        if self._size_real(I):
            self._initialize(t)
        else:
            self._assign(t)

    # Dimension by IndexRange + Initializer Function
    def _dimension_real[fxn: def(mut Array1D[Self.T]) capturing[_] -> None](mut self, I: IndexRange):
        if self._size_real(I):
            self._initialize()
        fxn(self)

    # Array< T > protected methods //////////////////////////////////////////

    # Copy Assignment (Array::operator =( Array const & ))
    def _base_assign(mut self, a: Self):
        debug_assert(self.size_ == a.size_)
        for i in range(self.size_):
            self.data_[i] = a.data_[i].copy()

    # Shift Setup
    def _shift_set(mut self, shift: Int):
        self.shift_ = shift

    # Shift Setup Without Setting Shifted Data Pointer
    def _shift_only_set(mut self, shift: Int):
        self.shift_ = shift

    # Active Array Size Setup
    def _size_set(mut self, size: Int):
        debug_assert(size <= self.capacity_)
        self.size_ = size

    # Resize a Real Array: Return Whether Reallocation Happened
    def _resize(mut self, size: Int) -> Bool:
        debug_assert(self.owner_)
        if (not self.mem_) or (self.capacity_ < size) or ((self.capacity_ == self.size_) and (size != self.size_)):
            self._destroy()
            self.capacity_ = size
            self.size_ = size
            self.data_ = Self.Aligned.allocate_zero(self.capacity_)
            self.mem_ = True
            return True  # Reallocated: Elements not constructed
        else:
            # Destruct removed elements: no-op on the List slots
            self.size_ = size
            return False  # Not reallocated

    # Reserve Capacity in a Real Array
    def _reserve_capacity(mut self, n: Int):
        debug_assert(self.owner_)
        if self.capacity_ < n:
            var new_data = Self.Aligned.allocate_zero(n)
            for i in range(self.size_):
                new_data[i] = Self._move_if(self.data_[i])
            self._destroy()
            self.capacity_ = n
            self.data_ = new_data^
            self.mem_ = True

    # Append Value by Copy in a Real Array
    def _do_push_back_copy(mut self, t: Self.T):
        self._do_push_back_move(t.copy())

    # Append Value by Move in a Real Array
    def _do_push_back_move(mut self, var t: Self.T):
        debug_assert(self.owner_)
        var new_size = self.size_ + 1
        if self.capacity_ < new_size:
            self.capacity_ = Int(min(UInt64(max(self.capacity_ << 1, new_size)), Self.max_size))
            var new_data = Self.Aligned.allocate_zero(self.capacity_)
            new_data[self.size_] = t^
            for i in range(self.size_):
                new_data[i] = Self._move_if(self.data_[i])
            self._destroy()
            self.data_ = new_data^
            self.mem_ = True
        else:
            self.data_[self.size_] = t^
        self.size_ = new_size

    # Insert Value by Copy in a Real Array
    def _do_insert_copy(mut self, pos: Int, t: Self.T) -> Int:
        debug_assert(self.owner_)
        debug_assert(0 <= pos and pos <= self.end())
        var new_size = self.size_ + 1
        var old_pos = pos
        var old_end = self.end()
        if self.capacity_ < new_size:
            self.capacity_ = Int(min(UInt64(max(self.capacity_ << 1, new_size)), Self.max_size))
            var new_data = Self.Aligned.allocate_zero(self.capacity_)
            var new_pos = pos
            new_data[new_pos] = t.copy()
            for i in range(0, old_pos):
                new_data[i] = Self._move_if(self.data_[i])
            for i in range(old_pos, old_end):
                new_data[i + 1] = Self._move_if(self.data_[i])
            self._destroy()
            self.size_ = new_size
            self.data_ = new_data^
            self.mem_ = True
            return new_pos
        else:
            if pos == old_end:
                self.data_[old_end] = t.copy()
            else:
                var tt = t.copy()
                self.data_[old_end] = Self._move_if(self.data_[old_end - 1])
                if self.size_ > 1:
                    self._move_or_copy_backward(old_pos, old_end - 1, old_end)
                self.data_[old_pos] = tt^
            self.size_ = new_size
            return old_pos

    # Append Value Constructed in Place in a Real Array
    def _do_emplace_back(mut self, var t: Self.T):
        self._do_push_back_move(t^)

    # Erase Iterator in a Real Array
    def _do_erase(mut self, pos: Int) -> Int:
        debug_assert(self.owner_)
        debug_assert(0 <= pos and pos < self.end())
        var old_end = self.end()
        self._move_or_copy(pos + 1, old_end, pos)
        self.size_ -= 1  # old_end->~T(): no-op on the List slot
        return pos

    # Swap
    def _swapB(mut self, mut v: Array1D[Self.T]):
        debug_assert(self.owner_)
        debug_assert(v.owner_)
        swap(self.capacity_, v.capacity_)
        swap(self.size_, v.size_)
        swap(self.mem_, v.mem_)
        swap(self.data_, v.data_)
        swap(self.shift_, v.shift_)

    # Initialize by Uniform Value
    def _initialize(mut self, u: Self.T):
        debug_assert(self.owner_)
        for i in range(self.size_):
            self.data_[i] = u.copy()

    # Initialize by Array
    def _initialize[U: ElementType, //](mut self, a: Array1D[U]):
        debug_assert(self.owner_)
        debug_assert(self.size_ == a.size_)
        for i in range(self.size_):
            self.data_[i] = _cast[Self.T, U](a.data_[i])

    # Initialize an Element
    def _initialize(mut self, i: Int, u: Self.T):
        debug_assert(self.owner_)
        self.data_[i] = u.copy()

    # Uniform Assignment
    def _assign(mut self, u: Self.T):
        debug_assert(self.owner_)
        for i in range(self.size_):
            self.data_[i] = u.copy()

    # Element Assignment
    def _assign(mut self, i: Int, u: Self.T):
        self.data_[i] = u.copy()

    # Assign Array
    def _assign[U: ElementType, //](mut self, a: Array1D[U]):
        debug_assert(self.size_ == a.size_)
        for i in range(self.size_):
            self.data_[i] = _cast[Self.T, U](a.data_[i])

    # Switch to Size Construction
    def _reconstruct_by_size(mut self, size: Int):
        debug_assert(self.owner_)
        self._destroy()
        self.capacity_ = size
        self.size_ = size
        self.data_ = Self.Aligned.allocate_zero(self.capacity_)
        self.mem_ = True
        comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
            var fill = Self.Traits.initial_array_value()
            for i in range(self.size_):
                self.data_[i] = fill.copy()

    # Conformable Move
    def _conformable_move(mut self, mut a: Array1D[Self.T]):
        debug_assert(self.owner_ == a.owner_)
        self._destroy()
        self.capacity_ = a.capacity_
        self.mem_ = a.mem_
        self.data_ = a.data_^
        a.data_ = List[Self.T]()
        a.capacity_ = 0
        a.size_ = 0
        a.mem_ = False
        a.shift_ = 0

    # Array Size Product of Specified Bounded Dimensional Sizes
    @staticmethod
    def _size_of(s1: Int) -> Int:
        debug_assert(_size_type(s1) != Self.npos)
        return s1

    # Array Size Product of Specified Bounded IndexRanges
    @staticmethod
    def _size_of(I1: IndexRange) -> Int:
        return Self._size_of(Int(I1.size()))

    # Move if Movable: the value moved out of x, leaving x in its moved-from state
    # (arithmetic types keep their value; other types are left as T(), as a moved-from
    # std::string is left empty)
    @staticmethod
    def _move_if(mut x: Self.T) -> Self.T:
        comptime if _is_arithmetic[Self.T]():
            return x.copy()
        else:
            var r = Self.T()
            swap(r, x)
            return r^

    # std::move( beg, end, out ) within data_ (offsets)
    def _move_or_copy(mut self, beg: Int, end: Int, dst: Int):
        for k in range(end - beg):
            self.data_[dst + k] = Self._move_if(self.data_[beg + k])

    # std::move_backward( beg, end, out_end ) within data_ (offsets)
    def _move_or_copy_backward(mut self, beg: Int, end: Int, out_end: Int):
        var n = end - beg
        for k in range(n):
            self.data_[out_end - 1 - k] = Self._move_if(self.data_[end - 1 - k])

    # A newly constructed element (new ( p ) T, or the OBJEXXFCL_ARRAY_INIT fill value)
    def _new_element(self) -> Self.T:
        comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
            return Self.Traits.initial_array_value()
        else:
            return Self.T()

    # Destruct Elements and Delete Array Memory (Doesn't Nullify Pointers)
    def _destroy(mut self):
        self.data_ = List[Self.T]()


# Swap (swap is a Mojo built-in: trailing underscore)
def swap_[T: ElementType](mut a: Array1D[T], mut b: Array1D[T]):
    _ = a.swap(b)


# Types (Array1D.fwd.hh)
comptime Array1D_bool = Array1D[Bool]
comptime Array1D_short = Array1D[Int16]
comptime Array1D_int = Array1D[Int32]
comptime Array1D_ushort = Array1D[UInt16]
comptime Array1D_size = Array1D[UInt64]
comptime Array1D_int32 = Array1D[Int32]
comptime Array1D_double = Array1D[Float64]
comptime Array1D_schar = Array1D[Int8]
comptime Array1D_string = Array1D[String]
