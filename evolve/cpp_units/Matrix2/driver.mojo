from unit import Mat2


def main():
    var m = Mat2(1.0, 2.0, 3.0, 4.0)
    var i = Mat2(1.0, 0.0, 0.0, 1.0)
    var p = m * i
    print(p.a)
    print(p.d)
    var s = m + m
    print(s.b)
    print(m.det())
