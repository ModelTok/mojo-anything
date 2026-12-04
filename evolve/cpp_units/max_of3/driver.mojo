from unit import max_of3


def main():
    print(max_of3[Int](4, 9, -2))
    print(max_of3[Int](-4, -9, -2))
    print(max_of3[Float64](0.25, -1.0, 0.125))
    print(max_of3[String]("pear", "apple", "zoo"))
    print(max_of3[String]("b", "B", "ab"))
