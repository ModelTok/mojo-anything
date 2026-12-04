def rev_helper(n: Int, acc: Int) -> Int:
    if n == 0:
        return acc
    return rev_helper(n // 10, acc * 10 + n % 10)


def reverse_number_rec(n: Int) -> Int:
    return rev_helper(n, 0)
