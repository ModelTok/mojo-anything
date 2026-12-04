# Optional: Optional Argument Wrapper (ObjexxFCL/Optional.hh, Optional.fwd.hh)
#
# Named ObjexxFCL__Optional: `Optional` would shadow Mojo's built-in Optional.
#
#  Optional< T >( lvalue )     -> ObjexxFCL__Optional[T](x)      points at the caller's x (writes go to x)
#  Optional< T >( rvalue / U ) -> ObjexxFCL__Optional[T](T(...)) owns a copy (Mojo picks the `var` overload)
#  Optional< T >( _ ) / ()     -> ObjexxFCL__Optional[T]()        not present
#  o = value                   -> o.__assign__(value)             writes through to the pointee
#  o = other                   -> o.__assign__(other)             rebinds (copies an owned value)
#  o = _                       -> o.__assign__(Omit())            clears
#  o() / implicit T conversion -> o()
#  Optional< T const >         -> ObjexxFCL__Optional[T]          (const is not part of a Mojo type)
#
# The pointee is reached through an untracked pointer, as the C++ holds a raw T *: the caller
# must keep the pointed-at value alive while the wrapper is used (as in C++).
# Not ported: operator<<( ostream, Optional ) (iostream).

from std.collections.optional import Optional as _StdOptional
from .Omit import Omit
from .TypeTraits import ElementType, _cast, _equal


struct ObjexxFCL__Optional[T: ElementType](Copyable, Defaultable, Movable):
    comptime Value = Self.T

    var ptr_: _StdOptional[Pointer[Self.T, MutUntrackedOrigin]]  # Pointer to object
    var own_: Bool  # Own the object?
    var box_: List[Self.T]  # Storage of an owned object (new T)

    # Creation //////////////////////////////////////////////////////////////

    # Default Constructor
    def __init__(out self):
        self.ptr_ = None
        self.own_ = False
        self.box_ = List[Self.T]()

    # Copy Constructor
    def __init__(out self, *, copy: Self):
        self.box_ = List[Self.T]()
        self.own_ = copy.own_
        if copy.own_:
            self.box_.append(copy().copy())  # new T( o() )
            self.ptr_ = Pointer(to=self.box_[0]).unsafe_origin_cast[MutUntrackedOrigin]()
        else:
            self.ptr_ = copy.ptr_

    # Value Constructor: points at val (T const & val). Mojo binds a `ref` argument to a
    # temporary as well, which would leave a dangling pointer, so this lvalue overload takes
    # `mut`: a mutable variable is pointed at, and a temporary or read-only value goes to the
    # rvalue constructor below and is owned (a copy, which reads the same).
    @implicit
    def __init__(out self, mut val: Self.T):
        self.ptr_ = Pointer(to=val).unsafe_origin_cast[MutUntrackedOrigin]()
        self.own_ = False
        self.box_ = List[Self.T]()

    # rvalue Constructor: owns a copy
    @implicit
    def __init__(out self, var val: Self.T):
        self.box_ = List[Self.T]()
        self.box_.append(val^)  # new T( val )
        self.ptr_ = Pointer(to=self.box_[0]).unsafe_origin_cast[MutUntrackedOrigin]()
        self.own_ = True

    # Value Constructor Template: owns T( u )
    def __init__[U: ElementType, //](out self, u: U):
        self = Self(_cast[Self.T, U](u))

    # Omit Constructor
    @implicit
    def __init__(out self, o: Omit):
        self = Self()

    # Assignment ////////////////////////////////////////////////////////////

    # Copy Assignment
    def __assign__(mut self, o: Self):
        self.box_ = List[Self.T]()
        self.own_ = o.own_
        if o.own_:
            self.box_.append(o().copy())
            self.ptr_ = Pointer(to=self.box_[0]).unsafe_origin_cast[MutUntrackedOrigin]()
        else:
            self.ptr_ = o.ptr_

    # Value Assignment (and rvalue Assignment): writes through to the pointee
    def __assign__(self, val: Self.T):
        debug_assert(Bool(self.ptr_))
        self.ptr_.value()[] = val.copy()

    # Value Assignment Template
    def __assign__[U: ElementType, //](self, val: U):
        debug_assert(Bool(self.ptr_))
        self.ptr_.value()[] = _cast[Self.T, U](val)

    # Omit Assignment
    def __assign__(mut self, o: Omit):
        self.box_ = List[Self.T]()
        self.ptr_ = None
        self.own_ = False

    # Operators /////////////////////////////////////////////////////////////

    # Value (operator()(), and the operator Tr / operator T & conversions)
    def __call__(self) -> ref[MutUntrackedOrigin] Self.T:
        debug_assert(Bool(self.ptr_))
        return self.ptr_.value()[]

    # Properties ////////////////////////////////////////////////////////////

    # Present?
    def present(self) -> Bool:
        return Bool(self.ptr_)

    # Own?
    def own(self) -> Bool:
        return self.own_

    # Modifiers /////////////////////////////////////////////////////////////

    # Clear
    def clear(mut self):
        self.box_ = List[Self.T]()
        self.ptr_ = None
        self.own_ = False

    # Comparison ////////////////////////////////////////////////////////////

    # Optional == Optional
    def __eq__(self, b: Self) -> Bool:
        if self.ptr_ and b.ptr_:
            return _equal[Self.T](self(), b())
        if (not self.ptr_) and (not b.ptr_):
            return True  # both nullptr
        return False

    # Optional != Optional
    def __ne__(self, b: Self) -> Bool:
        return not (self == b)

    # Optional == Value
    def __eq__(self, b: Self.T) -> Bool:
        return Bool(self.ptr_) and _equal[Self.T](self(), b)

    # Optional != Value
    def __ne__(self, b: Self.T) -> Bool:
        return not (self == b)


# Argument Present?
def present[T: ElementType](o: ObjexxFCL__Optional[T]) -> Bool:
    return o.present()


# Types (Optional.fwd.hh)
comptime Optional_bool = ObjexxFCL__Optional[Bool]
comptime Optional_short = ObjexxFCL__Optional[Int16]
comptime Optional_int = ObjexxFCL__Optional[Int32]
comptime Optional_long = ObjexxFCL__Optional[Int64]
comptime Optional_ushort = ObjexxFCL__Optional[UInt16]
comptime Optional_size = ObjexxFCL__Optional[UInt64]
comptime Optional_float = ObjexxFCL__Optional[Float32]
comptime Optional_char = ObjexxFCL__Optional[Int8]
comptime Optional_schar = ObjexxFCL__Optional[Int8]
comptime Optional_string = ObjexxFCL__Optional[String]
comptime Optional_bool_const = ObjexxFCL__Optional[Bool]
comptime Optional_short_const = ObjexxFCL__Optional[Int16]
comptime Optional_int_const = ObjexxFCL__Optional[Int32]
comptime Optional_long_const = ObjexxFCL__Optional[Int64]
comptime Optional_size_const = ObjexxFCL__Optional[UInt64]
comptime Optional_float_const = ObjexxFCL__Optional[Float32]
comptime Optional_double_const = ObjexxFCL__Optional[Float64]
comptime Optional_schar_const = ObjexxFCL__Optional[Int8]
comptime Optional_string_const = ObjexxFCL__Optional[String]
