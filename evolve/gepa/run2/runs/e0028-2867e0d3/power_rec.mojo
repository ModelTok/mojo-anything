def power_rec(base: Int, exp: Int) -> Int:
    if exp == 0:
        return 1
    return base * power_rec(base, exp - 1)
