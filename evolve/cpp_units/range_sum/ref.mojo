def range_sum(v: List[Int], lo: Int, hi: Int) -> Int:
    var s = 0
    for i in range(lo, hi + 1):
        s += v[i]
    return s
