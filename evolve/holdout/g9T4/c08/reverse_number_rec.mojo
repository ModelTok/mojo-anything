def rev_helper(n: Int, acc: Int) -> Int:
    if n == 0:
        return acc
    var q = n // 10
    if n < 0 and n % 10 != 0:
        q += 1
    return rev_helper(q, acc * 10 + n - q * 10)

def reverse_number_rec(n: Int) -> Int:
    return rev_helper(n, 0)
