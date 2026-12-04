from unit import Triple


def main():
    print(Triple[Int](5, 2, 8).mid())
    print(Triple[Int](-1, -1, -7).mid())
    print(Triple[Int](3, 3, 3).mid())
    print(Triple[Float64](3.5, 9.0, 1.5).mid())
    var a: Float64 = 0.1
    var b: Float64 = 0.2
    print(Triple[Float64](a, a + b, -0.5).mid())
    print(Triple[String]("pear", "apple", "fig").mid())
    print(Triple[String]("b", "B", "ba").mid())
    print("[" + Triple[String]("", "z", "a").mid() + "]")
