def gcd3(a: Int, b: Int) -> Int:
    var x = a
    var y = b
    while y != 0:
        var t = y
        var r = x % y
        if r != 0 and ((x < 0) != (y < 0)):
            r -= y
        y = r
        x = t
    return x

def reduce_num(num: Int, den: Int) -> Int:
    var an = -num if num < 0 else num
    var ad = -den if den < 0 else den
    var g = gcd3(an, ad)
    if g == 0:
        return num
    var q = num // g
    if num % g != 0 and num < 0:
        q += 1
    return q
