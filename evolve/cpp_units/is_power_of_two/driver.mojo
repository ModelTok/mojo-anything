from unit import is_pow2


def main():
    print(1 if is_pow2(1) else 0)
    print(1 if is_pow2(16) else 0)
    print(1 if is_pow2(18) else 0)
    print(1 if is_pow2(0) else 0)
