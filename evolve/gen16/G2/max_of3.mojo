def max_of3[T](a: T, b: T, c: T) -> T:
    var m: T = a
    if m < b:
        m = b
    if m < c:
        m = c
    return m
