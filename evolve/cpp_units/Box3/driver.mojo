from unit import Box3


def main():
    var b = Box3(0.0, 0.0, 0.0, 2.0, 3.0, 4.0)
    print(b.volume())
    print(Int(b.contains(1.0, 1.0, 1.0)))
    print(Int(b.contains(5.0, 1.0, 1.0)))
