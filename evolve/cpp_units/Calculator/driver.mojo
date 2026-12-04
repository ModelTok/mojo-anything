from unit import Calculator


def main():
    var c = Calculator()
    c.add(10.0)
    c.sub(3.0)
    c.mul(2.0)
    print(c.result())
    c.clear()
    c.add(5.0)
    c.mul(5.0)
    print(c.result())
    c.sub(1.0)
    print(c.result())
