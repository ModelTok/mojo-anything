def bitwise_abs(n: Int) -> Int:
    var mask = n >> 63
    return (n + mask) ^ mask
