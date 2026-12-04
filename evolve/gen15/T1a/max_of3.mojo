def max_of3[T: Comparable & Copyable & Movable](a: T, b: T, c: T) -> T:
    var m = a
    if m < b:
        m = b
    if m < c:
        m = c
    return m^
