def dispatch_op(op: Int, a: Int, b: Int) -> Int:
    if op == 0:
        return a + b
    elif op == 1:
        return a - b
    elif op == 2:
        return a * b
    elif op == 3:
        if b != 0:
            var q = a // b
            if a % b != 0 and ((a < 0) != (b < 0)):
                q += 1
            return q
        return 0
    else:
        return -1
