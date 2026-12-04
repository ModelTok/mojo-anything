"""Derive objexx/Array3D.mojo from objexx/Array2D.mojo (Array3D.hh is Array2D.hh with a third
dimension and without to_identity/is_identity/square); the output is then edited by hand-checked
replacements below. Run once; the result is the maintained file."""
import re
import sys

src = open(sys.argv[1]).read()
s = src

rep = [
    ("# Array2D: 2D Array (ObjexxFCL/Array2D.hh, with Array< T > and Array2< T > flattened in)",
     "# Array3D: 3D Array (ObjexxFCL/Array3D.hh, with Array< T > and Array3< T > flattened in)"),
    ("# Row-major (ObjexxFCL \"C\" variant): a(i1, i2) -> a[i1, i2] is data_[ i1 * z2_ + i2 - shift_ ].",
     "# Row-major (ObjexxFCL \"C\" variant): a(i1, i2, i3) -> a[i1, i2, i3] is\n# data_[ ( ( i1 * z2_ ) + i2 ) * z3_ + i3 - shift_ ]."),
    ("a( i1, i2 ) -> a[i1, i2]", "a( i1, i2, i3 ) -> a[i1, i2, i3]"),
    ("from .Array2 import Array2", "from .Array3 import Array3"),
    ("struct Array2D[T: ElementType](Array2, Copyable, Defaultable, Movable):", "struct Array3D[T: ElementType](Array3, Copyable, Defaultable, Movable):"),
    ("    # Data (Array2< T >)\n    var I1_: IndexRange  # Index range of dim 1\n    var I2_: IndexRange  # Index range of dim 2\n    var z1_: Int  # Size of dim 1\n    var z2_: Int  # Size of dim 2",
     "    # Data (Array3< T >)\n    var I1_: IndexRange  # Index range of dim 1\n    var I2_: IndexRange  # Index range of dim 2\n    var I3_: IndexRange  # Index range of dim 3\n    var z1_: Int  # Size of dim 1\n    var z2_: Int  # Size of dim 2\n    var z3_: Int  # Size of dim 3"),
    ("        self.I2_ = IndexRange()\n", "        self.I2_ = IndexRange()\n        self.I3_ = IndexRange()\n"),
    ("        self.z2_ = 0\n\n    # Copy Constructor", "        self.z2_ = 0\n        self.z3_ = 0\n\n    # Copy Constructor"),
    ("        self.I2_ = copy.I2_\n", "        self.I2_ = copy.I2_\n        self.I3_ = copy.I3_\n"),
    ("        self.z2_ = copy.z2_\n", "        self.z2_ = copy.z2_\n        self.z3_ = copy.z3_\n"),
    ("        self.I2_ = a.I2_\n", "        self.I2_ = a.I2_\n        self.I3_ = a.I3_\n"),
    ("        self.z2_ = a.z2_\n", "        self.z2_ = a.z2_\n        self.z3_ = a.z3_\n"),
    ("I1: IndexRange, I2: IndexRange", "I1: IndexRange, I2: IndexRange, I3: IndexRange"),
    ("(I1, I2, ", "(I1, I2, I3, "),
    ("(I1, I2)", "(I1, I2, I3)"),
    ("a.I1_, a.I2_", "a.I1_, a.I2_, a.I3_"),
    ("Array2D", "Array3D"),
    ("        self.z2_ = Int(I2.size())\n        self.capacity_ = Self._size_of(self.z1_, self.z2_)",
     "        self.z2_ = Int(I2.size())\n        self.z3_ = Int(I3.size())\n        self.capacity_ = Self._size_of(self.z1_, self.z2_, self.z3_)"),
    ("        self.I2_ = I2\n        self._setup_real()", "        self.I2_ = I2\n        self.I3_ = I3\n        self._setup_real()"),
    ("    # array( i1, i2 )\n    def __getitem__(ref self, i1: Int, i2: Int) -> ref[self.data_] Self.T:\n        debug_assert(self.contains(i1, i2))\n        return self.data_.unsafe_ptr()[unsafe_offset=((i1 * self.z2_) + i2) - self.shift_]",
     "    # array( i1, i2, i3 )\n    def __getitem__(ref self, i1: Int, i2: Int, i3: Int) -> ref[self.data_] Self.T:\n        debug_assert(self.contains(i1, i2, i3))\n        return self.data_.unsafe_ptr()[unsafe_offset=((((i1 * self.z2_) + i2) * self.z3_) + i3) - self.shift_]"),
    ("    def index(self, i1: Int, i2: Int) -> UInt64:\n        return _size_type(((i1 * self.z2_) + i2) - self.shift_)",
     "    def index(self, i1: Int, i2: Int, i3: Int) -> UInt64:\n        return _size_type(((((i1 * self.z2_) + i2) * self.z3_) + i3) - self.shift_)"),
    ("    def contains(self, i1: Int, i2: Int) -> Bool:\n        return self.I1_.contains(i1) and self.I2_.contains(i2)",
     "    def contains(self, i1: Int, i2: Int, i3: Int) -> Bool:\n        return self.I1_.contains(i1) and self.I2_.contains(i2) and self.I3_.contains(i3)"),
    ("        return (self.z1_ == a.z1_) and (self.z2_ == a.z2_)", "        return (self.z1_ == a.z1_) and (self.z2_ == a.z2_) and (self.z3_ == a.z3_)"),
    ("        return (self.I1_ == a.I1_) and (self.I2_ == a.I2_)", "        return (self.I1_ == a.I1_) and (self.I2_ == a.I2_) and (self.I3_ == a.I3_)"),
    ("        return 2\n", "        return 3\n"),
    ("    def I(self, d: Int) -> IndexRange:\n        if d == 2:", "    def I(self, d: Int) -> IndexRange:\n        if d == 3:\n            return self.I3_\n        if d == 2:"),
    ("    def l(self, d: Int) -> Int:\n        if d == 2:", "    def l(self, d: Int) -> Int:\n        if d == 3:\n            return self.l3()\n        if d == 2:"),
    ("    def u(self, d: Int) -> Int:\n        if d == 2:", "    def u(self, d: Int) -> Int:\n        if d == 3:\n            return self.u3()\n        if d == 2:"),
    ("    def size(self, d: Int) -> UInt64:\n        if d == 2:", "    def size(self, d: Int) -> UInt64:\n        if d == 3:\n            return _size_type(self.z3_)\n        if d == 2:"),
    ("    def isize(self, d: Int) -> Int:\n        if d == 2:", "    def isize(self, d: Int) -> Int:\n        if d == 3:\n            return self.isize3()\n        if d == 2:"),
    ("    def isize2(self) -> Int:\n        return self.z2_\n",
     "    def isize2(self) -> Int:\n        return self.z2_\n\n    def I3(self) -> IndexRange:\n        return self.I3_\n\n    def l3(self) -> Int:\n        return self.I3_.l()\n\n    def u3(self) -> Int:\n        return self.I3_.u()\n\n    def size3(self) -> UInt64:\n        return _size_type(self.z3_)\n\n    def isize3(self) -> Int:\n        return self.z3_\n"),
    ("        _ = self.I2_.clear()\n        self.z1_ = 0\n        self.z2_ = 0\n", "        _ = self.I2_.clear()\n        _ = self.I3_.clear()\n        self.z1_ = 0\n        self.z2_ = 0\n        self.z3_ = 0\n"),
    ("    # Clear on Move (Array2::clear_move)", "    # Clear on Move (Array3::clear_move)"),
    ("    # Swap (Array2::swap2)\n    def _swap2(", "    # Swap (Array3::swap3)\n    def _swap3("),
    ("self._swap2(v)", "self._swap3(v)"),
    ("        _ = self.I2_.swap(v.I2_)\n        swap(self.z1_, v.z1_)\n        swap(self.z2_, v.z2_)",
     "        _ = self.I2_.swap(v.I2_)\n        _ = self.I3_.swap(v.I3_)\n        swap(self.z1_, v.z1_)\n        swap(self.z2_, v.z2_)\n        swap(self.z3_, v.z3_)"),
    ("        self._shift_set((self.I1_.l() * self.z2_) + self.I2_.l())",
     "        self._shift_set((((self.I1_.l() * self.z2_) + self.I2_.l()) * self.z3_) + self.I3_.l())"),
    ("        _ = self.I2_.assign(I2)\n        self.z1_ = Int(self.I1_.size())\n        self.z2_ = Int(self.I2_.size())\n        self._shift_only_set((self.I1_.l() * self.z2_) + self.I2_.l())\n        return self._resize(Self._size_of(self.z1_, self.z2_))",
     "        _ = self.I2_.assign(I2)\n        _ = self.I3_.assign(I3)\n        self.z1_ = Int(self.I1_.size())\n        self.z2_ = Int(self.I2_.size())\n        self.z3_ = Int(self.I3_.size())\n        self._shift_only_set((((self.I1_.l() * self.z2_) + self.I2_.l()) * self.z3_) + self.I3_.l())\n        return self._resize(Self._size_of(self.z1_, self.z2_, self.z3_))"),
    ("    def _size_of(s1: Int, s2: Int) -> Int:\n        debug_assert(_size_type(s1) != Self.npos)\n        debug_assert(_size_type(s2) != Self.npos)\n        return s1 * s2",
     "    def _size_of(s1: Int, s2: Int) -> Int:\n        debug_assert(_size_type(s1) != Self.npos)\n        debug_assert(_size_type(s2) != Self.npos)\n        return s1 * s2\n\n    # Array Size Product of Specified Bounded Dimensional Sizes\n    @staticmethod\n    def _size_of(s1: Int, s2: Int, s3: Int) -> Int:\n        return Self._size_of(Self._size_of(s1, s2), s3)"),
    ("comptime Array3D_bool = Array3D[Bool]\ncomptime Array3D_short = Array3D[Int16]\ncomptime Array3D_int = Array3D[Int32]\ncomptime Array3D_ushort = Array3D[UInt16]\ncomptime Array3D_double = Array3D[Float64]\ncomptime Array3D_string = Array3D[String]",
     "comptime Array3D_bool = Array3D[Bool]\ncomptime Array3D_int = Array3D[Int32]"),
    ("# Types (Array3D.fwd.hh)", "# Types (Array3D.fwd.hh)"),
]
for a, b in rep:
    if a not in s:
        sys.exit("missing: " + a[:80])
    s = s.replace(a, b)

# Remove the 2D-only members: is_identity, square, to_identity, _elements_equal
def cut(s, start, end):
    i = s.index(start)
    j = s.index(end, i)
    return s[:i] + s[j:]

s = cut(s, "    # Is Identity?\n", "    # Inspector ")
s = cut(s, "    # Set to the Identity Matrix\n", "    # Dimension by IndexRange\n    def allocate")
s = s.replace("    _cast,\n    _equal,\n)", "    _cast,\n)")
open(sys.argv[2], "w").write(s)
