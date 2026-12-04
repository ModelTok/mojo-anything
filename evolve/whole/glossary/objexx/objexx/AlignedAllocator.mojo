# AlignedAllocator: Aligned Memory Allocator (ObjexxFCL/AlignedAllocator.hh, align.hh)
#
# The raw aligned block (void * mem_ / T * data_) becomes a List[T] whose length is the block's
# capacity. ::operator new leaves elements unconstructed: the slots hold T() (for numbers 0;
# reading an unconstructed element is undefined in C++). OBJEXXFCL_ALIGN only changes the
# address of the block, which nothing in the API observes; it is kept as a constant.

from std.os import abort
from std.sys import size_of
from .TypeTraits import ElementType

comptime OBJEXXFCL_ALIGN: Int = 64  # EnergyPlus: -DOBJEXXFCL_ALIGN=64 (align.hh raises it to at least the AUTO value)


struct AlignedAllocator[T: ElementType]:
    # Raw allocation size including optional alignment padding
    @staticmethod
    def allocation_size(n: UInt64) -> UInt64:
        comptime alignment_overhead: UInt64 = UInt64(OBJEXXFCL_ALIGN - 1) if OBJEXXFCL_ALIGN > 0 else 0
        comptime max_size: UInt64 = UInt64(Int64.MAX)  # numeric_limits< ptrdiff_t >::max()
        comptime elem: UInt64 = UInt64(size_of[Self.T]())
        if n > (max_size - alignment_overhead) // elem:
            abort("std::bad_array_new_length")  # C++ throws
        return (n * elem) + alignment_overhead

    # Allocate Raw Array Memory with ::operator new Even if Size is Zero
    @staticmethod
    def allocate_zero(n: Int) -> List[Self.T]:
        _ = Self.allocation_size(UInt64(n))
        var mem = List[Self.T](capacity=n)
        for _ in range(n):
            mem.append(Self.T())
        return mem^

    # Allocate Raw Array Memory with ::operator new (C++ returns nullptr for n == 0)
    @staticmethod
    def allocate(n: Int) -> List[Self.T]:
        return Self.allocate_zero(n)
