def max_of3[T: Copyable & Movable & Comparable](a: T, b: T, c: T) -> T:
    var m = a.copy()
    if m < b:
        m = b.copy()
    if m < c:
        m = c.copy()
    return m^
