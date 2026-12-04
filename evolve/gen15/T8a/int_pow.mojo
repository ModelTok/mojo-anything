def int_pow(base: Int, exp: Int) -> Int:
    if exp == 0:
        return 1
    var half = int_pow(base, exp // 2)
    return half * half if exp % 2 == 0 else half * half * base
