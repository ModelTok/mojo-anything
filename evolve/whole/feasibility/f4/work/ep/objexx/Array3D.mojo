# Array3D: 3D Array (ObjexxFCL/Array3D.hh, with Array< T > and Array3< T > flattened in)
#
# Row-major (ObjexxFCL "C" variant): a(i1, i2, i3) -> a[i1, i2, i3] is
# data_[ ( ( i1 * z2_ ) + i2 ) * z3_ + i3 - shift_ ].
# Mapping rules as in Array1D.mojo: a( i1, i2, i3 ) -> a[i1, i2, i3], a[ l ] -> a[linear=l],
# operator= -> __assign__, copy constructor -> .copy(), initializer list -> List[T].
# The std::vector-like protected helpers of Array< T > (do_push_back_*, do_insert_copy,
# do_emplace_back, do_erase, reserve_capacity) are only reachable from Array1D and live there.

from std.collections.optional import Optional as _StdOptional
from .AlignedAllocator import AlignedAllocator
from .Array3 import Array3
from .BArray import npos as _npos, max_size as _max_size
from .IndexRange import IndexRange, _size_type
from .InitializerSentinel import InitializerSentinel
from .TypeTraits import (
    ElementType,
    TypeTraits,
    OBJEXXFCL_ARRAY_INIT,
    OBJEXXFCL_ARRAY_INIT_DEBUG,
    _cast,
)


struct Array3D[T: ElementType](Array3, Copyable, Defaultable, Movable):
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
    # Data (Array3< T >)
    var I1_: IndexRange  # Index range of dim 1
    var I2_: IndexRange  # Index range of dim 2
    var I3_: IndexRange  # Index range of dim 3
    var z1_: Int  # Size of dim 1
    var z2_: Int  # Size of dim 2
    var z3_: Int  # Size of dim 3

    # Creation ////////////////////////////////////////////////////////////////

    # Default Constructor
    def __init__(out self):
        self.owner_ = True
        self.capacity_ = 0
        self.size_ = 0
        self.mem_ = False
        self.data_ = List[Self.T]()
        self.shift_ = 0
        self.I1_ = IndexRange()
        self.I2_ = IndexRange()
        self.I3_ = IndexRange()
        self.z1_ = 0
        self.z2_ = 0
        self.z3_ = 0

    # Copy Constructor
    def __init__(out self, *, copy: Self):
        self.owner_ = True
        self.capacity_ = copy.size_
        self.size_ = self.capacity_
        self.mem_ = copy.mem_
        self.data_ = Self.Aligned.allocate_zero(self.capacity_) if copy.mem_ else List[Self.T]()
        self.shift_ = copy.shift_
        self.I1_ = copy.I1_
        self.I2_ = copy.I2_
        self.I3_ = copy.I3_
        self.z1_ = copy.z1_
        self.z2_ = copy.z2_
        self.z3_ = copy.z3_
        for i in range(self.size_):
            self.data_[i] = copy.data_[i].copy()

    # Copy Constructor Template (and Super Constructor Template: Array2< U > is Array3D[U])
    def __init__[U: ElementType, //](out self, a: Array3D[U]):
        self.owner_ = True
        self.capacity_ = a.size_
        self.size_ = self.capacity_
        self.mem_ = a.mem_
        self.data_ = Self.Aligned.allocate_zero(self.capacity_) if a.mem_ else List[Self.T]()
        self.shift_ = a.shift_
        self.I1_ = a.I1_
        self.I2_ = a.I2_
        self.I3_ = a.I3_
        self.z1_ = a.z1_
        self.z2_ = a.z2_
        self.z3_ = a.z3_
        for i in range(self.size_):
            self.data_[i] = _cast[Self.T, U](a.data_[i])

    # IndexRange Constructor
    def __init__(out self, I1: IndexRange, I2: IndexRange, I3: IndexRange):
        self = Self(I1, I2, I3, InitializerSentinel())
        comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
            self._initialize()

    # IndexRange + Initializer Value Constructor
    def __init__(out self, I1: IndexRange, I2: IndexRange, I3: IndexRange, t: Self.T):
        self = Self(I1, I2, I3, InitializerSentinel())
        self._initialize(t)

    # IndexRange + Initializer Function Constructor
    def __init__[fxn: def(mut Array3D[Self.T]) capturing[_] -> None](out self, I1: IndexRange, I2: IndexRange, I3: IndexRange):
        self = Self(I1, I2, I3, InitializerSentinel())
        self._initialize[fxn]()

    # IndexRange + Initializer List Constructor Template
    def __init__(out self, I1: IndexRange, I2: IndexRange, I3: IndexRange, l: List[Self.T]):
        self = Self(I1, I2, I3, InitializerSentinel())
        debug_assert(self.size_ == len(l))
        self.capacity_ = len(l)
        self.size_ = self.capacity_
        self.data_ = Self.Aligned.allocate_zero(self.capacity_)
        for i in range(self.size_):
            self.data_[i] = l[i].copy()

    # IndexRange + Super Constructor Template
    def __init__[U: ElementType, //](out self, I1: IndexRange, I2: IndexRange, I3: IndexRange, a: Array3D[U]):
        self = Self(I1, I2, I3, InitializerSentinel())
        debug_assert(self.conformable(a))
        self._initialize(a)

    # Super + IndexRange Constructor Template
    def __init__[U: ElementType, //](out self, a: Array3D[U], I1: IndexRange, I2: IndexRange, I3: IndexRange):
        self = Self(I1, I2, I3, InitializerSentinel())
        debug_assert(self.conformable(a))
        self._initialize(a)

    # IndexRange Raw Constructor (private): elements left unconstructed
    def __init__(out self, I1: IndexRange, I2: IndexRange, I3: IndexRange, initialized: InitializerSentinel):
        self.owner_ = True
        self.z1_ = Int(I1.size())
        self.z2_ = Int(I2.size())
        self.z3_ = Int(I3.size())
        self.capacity_ = Self._size_of(self.z1_, self.z2_, self.z3_)
        self.size_ = self.capacity_
        self.mem_ = True
        self.data_ = Self.Aligned.allocate_zero(self.capacity_)
        self.shift_ = 0
        self.I1_ = I1
        self.I2_ = I2
        self.I3_ = I3
        self._setup_real()

    # Assignment: Array /////////////////////////////////////////////////////

    # Copy Assignment
    def __assign__(mut self, a: Self):
        if self.conformable(a) or (not self._size_real(a.I1_, a.I2_, a.I3_)):
            debug_assert(self.size_ == a.size_)
            for i in range(self.size_):
                self.data_[i] = a.data_[i].copy()
        else:
            self._initialize(a)

    # Move Assignment
    def __assign__(mut self, var a: Self):
        if self.conformable(a):
            self._conformable_move(a)
        else:
            debug_assert(self.owner_ == a.owner_)
            self._destroy()
            self.capacity_ = a.capacity_
            self.size_ = a.size_
            self.mem_ = a.mem_
            self.data_ = a.data_^
            a.data_ = List[Self.T]()
            self.shift_ = a.shift_
            self.I1_ = a.I1_
            self.I2_ = a.I2_
            self.I3_ = a.I3_
            self.z1_ = a.z1_
            self.z2_ = a.z2_
            self.z3_ = a.z3_
        a._clear_move()

    # Super Assignment Template
    def __assign__[U: ElementType, //](mut self, a: Array3D[U]):
        if self.conformable(a) or (not self._size_real(a.I1_, a.I2_, a.I3_)):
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

    # Assignment: Value /////////////////////////////////////////////////////

    # = Value
    def __assign__(mut self, t: Self.T):
        if self.mem_:
            for i in range(self.size_):
                self.data_[i] = t.copy()

    # Subscript /////////////////////////////////////////////////////////////

    # array( i1, i2, i3 )
    def __getitem__(ref self, i1: Int, i2: Int, i3: Int) -> ref[self.data_] Self.T:
        debug_assert(self.contains(i1, i2, i3))
        return self.data_.unsafe_ptr()[unsafe_offset=((((i1 * self.z2_) + i2) * self.z3_) + i3) - self.shift_]

    # array[ i ]: Linear Subscript
    def __getitem__(ref self, *, linear: Int) -> ref[self.data_] Self.T:
        debug_assert(linear < self.size_)
        return self.data_.unsafe_ptr()[unsafe_offset=linear]

    # Linear Index
    def index(self, i1: Int, i2: Int, i3: Int) -> UInt64:
        return _size_type(((((i1 * self.z2_) + i2) * self.z3_) + i3) - self.shift_)

    # Predicate /////////////////////////////////////////////////////////////

    def owner(self) -> Bool:
        return self.owner_

    def proxy(self) -> Bool:
        return not self.owner_

    def active(self) -> Bool:
        return self.mem_

    def allocated(self) -> Bool:
        return self.mem_

    def empty(self) -> Bool:
        return self.size_ == 0

    def size_bounded(self) -> Bool:
        return _size_type(self.size_) != Self.npos

    # Contains Indexed Element?
    def contains(self, i1: Int, i2: Int, i3: Int) -> Bool:
        return self.I1_.contains(i1) and self.I2_.contains(i2) and self.I3_.contains(i3)

    # Conformable?
    def conformable[U: ElementType, //](self, a: Array3D[U]) -> Bool:
        return (self.z1_ == a.z1_) and (self.z2_ == a.z2_) and (self.z3_ == a.z3_)

    # Equal Dimensions?
    def equal_dimensions[U: ElementType, //](self, a: Array3D[U]) -> Bool:
        return (self.I1_ == a.I1_) and (self.I2_ == a.I2_) and (self.I3_ == a.I3_)

    # Inspector /////////////////////////////////////////////////////////////

    def rank(self) -> Int:
        return 3

    def capacity(self) -> UInt64:
        return _size_type(self.capacity_)

    def size(self) -> UInt64:
        return _size_type(self.size_)

    def isize(self) -> Int:
        return self.size_

    # IndexRange of a Dimension
    def I(self, d: Int) -> IndexRange:
        if d == 3:
            return self.I3_
        if d == 2:
            return self.I2_
        debug_assert(d == 1)
        return self.I1_

    # Lower Index of a Dimension
    def l(self, d: Int) -> Int:
        if d == 3:
            return self.l3()
        if d == 2:
            return self.l2()
        debug_assert(d == 1)
        return self.l1()

    # Upper Index of a Dimension
    def u(self, d: Int) -> Int:
        if d == 3:
            return self.u3()
        if d == 2:
            return self.u2()
        debug_assert(d == 1)
        return self.u1()

    # Size of a Dimension
    def size(self, d: Int) -> UInt64:
        if d == 3:
            return _size_type(self.z3_)
        if d == 2:
            return _size_type(self.z2_)
        debug_assert(d == 1)
        return _size_type(self.z1_)

    # Size of a Dimension
    def isize(self, d: Int) -> Int:
        if d == 3:
            return self.isize3()
        if d == 2:
            return self.isize2()
        debug_assert(d == 1)
        return self.isize1()

    def I1(self) -> IndexRange:
        return self.I1_

    def l1(self) -> Int:
        return self.I1_.l()

    def u1(self) -> Int:
        return self.I1_.u()

    def size1(self) -> UInt64:
        return _size_type(self.z1_)

    def isize1(self) -> Int:
        return self.z1_

    def I2(self) -> IndexRange:
        return self.I2_

    def l2(self) -> Int:
        return self.I2_.l()

    def u2(self) -> Int:
        return self.I2_.u()

    def size2(self) -> UInt64:
        return _size_type(self.z2_)

    def isize2(self) -> Int:
        return self.z2_

    def I3(self) -> IndexRange:
        return self.I3_

    def l3(self) -> Int:
        return self.I3_.l()

    def u3(self) -> Int:
        return self.I3_.u()

    def size3(self) -> UInt64:
        return _size_type(self.z3_)

    def isize3(self) -> Int:
        return self.z3_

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
        if self.owner_:
            self._destroy()
        self.capacity_ = 0
        self.size_ = 0
        self.mem_ = False
        self.data_ = List[Self.T]()
        self.shift_ = 0
        _ = self.I1_.clear()
        _ = self.I2_.clear()
        _ = self.I3_.clear()
        self.z1_ = 0
        self.z2_ = 0
        self.z3_ = 0
        return self

    # Dimension by IndexRange
    def allocate(mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange) -> ref[self] Self:
        self._dimension_real(I1, I2, I3)
        return self

    # Dimension by Array Template
    def allocate[U: ElementType, //](mut self, a: Array3D[U]) -> ref[self] Self:
        self._dimension_real(a.I1_, a.I2_, a.I3_)
        return self

    # Deallocate
    def deallocate(mut self) -> ref[self] Self:
        _ = self.clear()
        return self

    # Dimension by IndexRange
    def dimension(mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange) -> ref[self] Self:
        self._dimension_real(I1, I2, I3)
        return self

    # Dimension by IndexRange + Initializer Value
    def dimension(mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange, t: Self.T) -> ref[self] Self:
        self._dimension_real(I1, I2, I3, t)
        return self

    # Dimension by IndexRange + Initializer Function
    def dimension[
        fxn: def(mut Array3D[Self.T]) capturing[_] -> None
    ](mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange) -> ref[self] Self:
        self._dimension_real[fxn](I1, I2, I3)
        return self

    # Dimension by Array Template
    def dimension[U: ElementType, //](mut self, a: Array3D[U]) -> ref[self] Self:
        self._dimension_real(a.I1_, a.I2_, a.I3_)
        return self

    # Dimension by Array + Initializer Value Template
    def dimension[U: ElementType, //](mut self, a: Array3D[U], t: Self.T) -> ref[self] Self:
        self._dimension_real(a.I1_, a.I2_, a.I3_, t)
        return self

    # Dimension by Array + Initializer Function Template
    def dimension[
        U: ElementType, //, fxn: def(mut Array3D[Self.T]) capturing[_] -> None
    ](mut self, a: Array3D[U]) -> ref[self] Self:
        self._dimension_real[fxn](a.I1_, a.I2_, a.I3_)
        return self

    # Swap
    def swap(mut self, mut v: Array3D[Self.T]) -> ref[self] Self:
        self._swap3(v)
        return self

    # Functions (protected) /////////////////////////////////////////////////

    # Dimension by IndexRange
    def _dimension_assign(mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange) -> Bool:
        return self._size_real(I1, I2, I3)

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
    def _initialize[fxn: def(mut Array3D[Self.T]) capturing[_] -> None](mut self):
        self._initialize()
        fxn(self)

    # Assignment to Default State
    def _assign(mut self):
        comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
            var fill = Self.Traits.initial_array_value()
            for i in range(self.size_):
                self.data_[i] = fill.copy()

    # Clear on Move (Array3::clear_move)
    def _clear_move(mut self):
        _ = self.I1_.clear()
        _ = self.I2_.clear()
        _ = self.I3_.clear()
        self.z1_ = 0
        self.z2_ = 0
        self.z3_ = 0

    # Swap (Array3::swap3)
    def _swap3(mut self, mut v: Array3D[Self.T]):
        self._swapB(v)
        _ = self.I1_.swap(v.I1_)
        _ = self.I2_.swap(v.I2_)
        _ = self.I3_.swap(v.I3_)
        swap(self.z1_, v.z1_)
        swap(self.z2_, v.z2_)
        swap(self.z3_, v.z3_)

    # Functions (private) ///////////////////////////////////////////////////

    # Set Up for IndexRange Constructor
    def _setup_real(mut self):
        self._shift_set((((self.I1_.l() * self.z2_) + self.I2_.l()) * self.z3_) + self.I3_.l())

    # Size by IndexRange
    def _size_real(mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange) -> Bool:
        _ = self.I1_.assign(I1)
        _ = self.I2_.assign(I2)
        _ = self.I3_.assign(I3)
        self.z1_ = Int(self.I1_.size())
        self.z2_ = Int(self.I2_.size())
        self.z3_ = Int(self.I3_.size())
        self._shift_only_set((((self.I1_.l() * self.z2_) + self.I2_.l()) * self.z3_) + self.I3_.l())
        return self._resize(Self._size_of(self.z1_, self.z2_, self.z3_))

    # Dimension by IndexRange
    def _dimension_real(mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange):
        if self._size_real(I1, I2, I3):
            self._initialize()
        else:
            comptime if OBJEXXFCL_ARRAY_INIT or OBJEXXFCL_ARRAY_INIT_DEBUG:
                self._assign()

    # Dimension by IndexRange + Initializer Value
    def _dimension_real(mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange, t: Self.T):
        if self._size_real(I1, I2, I3):
            self._initialize(t)
        else:
            self._assign(t)

    # Dimension by IndexRange + Initializer Function
    def _dimension_real[
        fxn: def(mut Array3D[Self.T]) capturing[_] -> None
    ](mut self, I1: IndexRange, I2: IndexRange, I3: IndexRange):
        if self._size_real(I1, I2, I3):
            self._initialize()
        fxn(self)

    # Array< T > protected methods //////////////////////////////////////////

    def _shift_set(mut self, shift: Int):
        self.shift_ = shift

    def _shift_only_set(mut self, shift: Int):
        self.shift_ = shift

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
            self.size_ = size
            return False  # Not reallocated

    # Swap
    def _swapB(mut self, mut v: Array3D[Self.T]):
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
    def _initialize[U: ElementType, //](mut self, a: Array3D[U]):
        debug_assert(self.owner_)
        debug_assert(self.size_ == a.size_)
        for i in range(self.size_):
            self.data_[i] = _cast[Self.T, U](a.data_[i])

    # Initialize an Element
    def _initialize(mut self, i: Int, u: Self.T):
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
    def _assign[U: ElementType, //](mut self, a: Array3D[U]):
        debug_assert(self.size_ == a.size_)
        for i in range(self.size_):
            self.data_[i] = _cast[Self.T, U](a.data_[i])

    # Switch to Size Construction
    def _reconstruct_by_size(mut self, size: Int):
        self._destroy()
        self.capacity_ = size
        self.size_ = size
        self.data_ = Self.Aligned.allocate_zero(self.capacity_)
        self.mem_ = True
        self._assign()

    # Conformable Move
    def _conformable_move(mut self, mut a: Array3D[Self.T]):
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
    def _size_of(s1: Int, s2: Int) -> Int:
        debug_assert(_size_type(s1) != Self.npos)
        debug_assert(_size_type(s2) != Self.npos)
        return s1 * s2

    # Array Size Product of Specified Bounded Dimensional Sizes
    @staticmethod
    def _size_of(s1: Int, s2: Int, s3: Int) -> Int:
        return Self._size_of(Self._size_of(s1, s2), s3)

    # Destruct Elements and Delete Array Memory
    def _destroy(mut self):
        self.data_ = List[Self.T]()


# Swap (swap is a Mojo built-in: trailing underscore)
def swap_[T: ElementType](mut a: Array3D[T], mut b: Array3D[T]):
    _ = a.swap(b)


# Types (Array3D.fwd.hh)
comptime Array3D_bool = Array3D[Bool]
comptime Array3D_int = Array3D[Int32]
