from unit import merge_sum


def main() raises:
    var k1: List[String] = ["x", "y"]
    var v1: List[Int] = [10, 20]
    var k2: List[String] = ["y", "z"]
    var v2: List[Int] = [5, 7]
    print(merge_sum(k1, v1, k2, v2, "x"))
    print(merge_sum(k1, v1, k2, v2, "y"))
    print(merge_sum(k1, v1, k2, v2, "z"))
    print(merge_sum(k1, v1, k2, v2, "w"))
    var k3: List[String] = ["a", "a", "b", "a"]
    var v3: List[Int] = [1, -4, 9, 100]
    var k4: List[String] = ["b", "", "a"]
    var v4: List[Int] = [-9, 3, -50]
    var e = List[String]()
    var ev = List[Int]()
    print(merge_sum(k3, v3, k4, v4, "a"))
    print(merge_sum(k3, v3, k4, v4, "b"))
    print(merge_sum(k3, v3, k4, v4, ""))
    print(merge_sum(k3, v3, e, ev, "a"))
    print(merge_sum(e, ev, k4, v4, "b"))
    print(merge_sum(e, ev, e, ev, "a"))
    var k5: List[String] = ["été", "A", "a"]
    var v5: List[Int] = [1000000000, 1, 2]
    print(merge_sum(k5, v5, k5, v5, "A"))
    print(merge_sum(k5, v5, k5, v5, "été"))
