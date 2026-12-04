from unit import Interval2


def main():
    var a = Interval2(1.0, 5.0)
    var b = Interval2(3.0, 8.0)
    var s = a + b
    print(s.lo)
    print(s.hi)
    var m = a * 2.0
    print(m.lo)
    print(m.hi)
    print(a.width())
    print(Int(a.contains(3.0)))
    print(Int(a.contains(7.0)))
    print(Int(a.overlaps(b)))
    print(Int(a.overlaps(Interval2(6.0, 9.0))))
    print(Int(a == a))
