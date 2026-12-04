def int_pow(base: Int, exp: Int) -> Int:
    if exp == 0:
        return 1
    var half = int_pow(base, exp // 2)
    if exp % 2 == 0:
        return half * half
    return half * half * base

def main():
    var _half = int_pow(2, 10)
