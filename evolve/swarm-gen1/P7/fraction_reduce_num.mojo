def gcd3(a: Int, b: Int) -> Int:
    var b = a
    var d = b
    while d != 0:
        var e = d
        d = b % d
        b = e
    return b

def reduce_num(num: Int, den: Int) -> Int:
    var an = -num if num < 0 else num
    var ad = -den if den < 0 else den
    var g = gcd3(an, ad)
    if g == 0:
        return num
    return num // g
