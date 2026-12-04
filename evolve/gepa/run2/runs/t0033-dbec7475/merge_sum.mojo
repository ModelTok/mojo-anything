from std.collections import Dict


def merge_sum(k1: List[String], v1: List[Int], k2: List[String], v2: List[Int], target: String) raises -> Int:
    var m = Dict[String, Int]()
    for i in range(len(k1)):
        m[k1[i]] = m.get(k1[i], 0) + v1[i]
    for i in range(len(k2)):
        m[k2[i]] = m.get(k2[i], 0) + v2[i]
    return m.get(target, 0)
