def gray_code(n: Int) -> Int:
    return n ^ (n >> 1)
