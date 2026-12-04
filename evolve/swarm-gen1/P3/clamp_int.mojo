def clamp_int(x: Int, lo: Int, hi: Int) -> Int:
    return lo if x < lo else (hi if x > hi else x)
