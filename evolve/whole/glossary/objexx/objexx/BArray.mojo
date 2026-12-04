# BArray: Array Abstract Base Class (ObjexxFCL/BArray.hh)
#
# A class with no data and only static constants becomes a trait (the base every array
# conforms to) plus its static data as module-level comptime values. Each array struct
# also carries them as `comptime npos` / `comptime max_size` members (inherited statics).
#
# size_type (std::size_t) is UInt64 in the public API; difference_type (std::ptrdiff_t) is Int.

comptime npos: UInt64 = UInt64.MAX  # Unbounded "size": size_type( -1 )
comptime max_size: UInt64 = UInt64.MAX - 1  # Max array size: size_type( -1 ) - size_type( 1 )


trait BArray:
    pass
