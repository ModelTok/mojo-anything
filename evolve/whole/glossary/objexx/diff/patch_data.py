"""Replace the data() pointer accessor of the array structs by data(), data_beg(), data_end()
returning an Optional pointer (C++ T * that may be nullptr)."""
import sys

OLD = '''    # Data Pointer
    def data(ref self) -> type_of(self.data_.unsafe_ptr()):
        return self.data_.unsafe_ptr()
'''
NEW = '''    # Data Pointer (T * -> Optional pointer: None is nullptr)
    def data(self) -> _StdOptional[Pointer[Self.T, MutUntrackedOrigin]]:
        if not self.mem_ or self.capacity_ == 0:
            return None  # A zero-size block has no element to point at
        return Pointer(to=self.data_[0]).unsafe_origin_cast[MutUntrackedOrigin]()

    # Data Begin Pointer
    def data_beg(self) -> _StdOptional[Pointer[Self.T, MutUntrackedOrigin]]:
        return self.data()

    # Data End Pointer (last element)
    def data_end(self) -> _StdOptional[Pointer[Self.T, MutUntrackedOrigin]]:
        if self.mem_ and self.size_ > 0:
            return Pointer(to=self.data_[self.size_ - 1]).unsafe_origin_cast[MutUntrackedOrigin]()
        return None
'''
for p in sys.argv[1:]:
    s = open(p).read()
    if OLD not in s:
        sys.exit("no data() in " + p)
    s = s.replace(OLD, NEW)
    s = s.replace("from .AlignedAllocator import AlignedAllocator\n",
                  "from std.collections.optional import Optional as _StdOptional\nfrom .AlignedAllocator import AlignedAllocator\n", 1)
    open(p, "w").write(s)
