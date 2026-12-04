def is_pow2(n: Int) -> Bool:
    return n > 0 and (n & (n - 1)) == 0
