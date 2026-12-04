from unit import TimeSpan


def show(t: TimeSpan):
    print(t.secs)
    print(t.hours())
    print(t.minutes())
    print(t.seconds())


def main():
    var a = TimeSpan(1, 30, 0)
    var b = TimeSpan(0, 45, 30)
    show(a + b)
    show(a - b)
    show(b - a)
    show(b * 2)
    show(a * -3)
    show(TimeSpan(0, -1, 5))
    show(TimeSpan(-2, 0, 0) + TimeSpan(0, 0, 1))
    print(Int(b < a))
    print(Int(a < b))
    print(Int(a == a))
    print(Int(a == b))
    print(Int(TimeSpan(0, 90, 0) == a))
