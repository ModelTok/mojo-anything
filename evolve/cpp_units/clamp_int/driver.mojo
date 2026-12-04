from unit import clamp_int


def main():
    print(clamp_int(5, 0, 10))
    print(clamp_int(-3, 0, 10))
    print(clamp_int(99, 0, 10))
    print(clamp_int(0, 0, 10))
