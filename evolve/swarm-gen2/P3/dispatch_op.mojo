def dispatch_op(op: Int, a: Int, b: Int) -> Int:
    if op == 0:
        return a + b
    if op == 1:
        return a - b
    if op == 2:
        return a * b
    if op == 3:
        if b != 0:
            return a // b
        return 0
    return -1
