def parse_positive(n: Int) raises -> Int:
    if n <= 0:
        raise Error("must be positive")
    var total: Int = 0
    for i in 1..=n:
        total += i
    return total
