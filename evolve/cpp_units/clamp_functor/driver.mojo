from unit import IntFn, Clamp, make_clamp


def main():
    var c = make_clamp(0, 10)
    print(c.call(-5))
    print(c.call(7))
    print(c.call(15))
