def int_pow(base: Int, exp: Int) -> Int:
    if exp == 0:
        return 1
    var half_exp = exp // 2
    if exp < 0 and exp % 2 != 0:
        half_exp += 1
    var half = int_pow(base, half_exp)
    if exp % 2 == 0:
        return half * half
    return half * half * base
