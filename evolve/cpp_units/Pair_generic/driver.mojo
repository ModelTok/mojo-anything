from unit import Pair


def main():
    var p = Pair[Int](3, 1)
    print(p.smaller())
    print(p.swapped().first)
    var q = Pair[Float64](-0.5, 2.5)
    print(q.smaller())
    print(q.swapped().second)
    var r = Pair[String]("b", "a")
    print(r.smaller())
    print(r.swapped().first)
