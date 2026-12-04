def factorial_iter(n: Int) -> Int:
    var r = 1
    for i in range(2, n + 1):
        r *= i
    return r
