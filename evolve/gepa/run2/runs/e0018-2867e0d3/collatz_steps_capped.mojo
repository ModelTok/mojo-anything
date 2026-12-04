def collatz(n: Int, cap: Int) -> Int:
    var x = n
    var steps = 0
    while x != 1 and steps < cap:
        if x % 2 == 0:
            x = x // 2
        else:
            x = 3 * x + 1
        steps += 1
    return steps
