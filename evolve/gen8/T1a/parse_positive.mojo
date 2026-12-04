def parse_positive(n: Int) raises -> Int:
    if n <= 0:
        raise Error("must be positive")
    var total: Int = 0
    for i in range(1, n + 1):
        total += i
    return total
