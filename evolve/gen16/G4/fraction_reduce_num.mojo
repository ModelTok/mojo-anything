def gcd3(mut a: Int, mut b: Int) -> Int:
    while b != 0:
        var t = b
        b = a % b
        a = t
    return a

def reduce_num(num: Int, den: Int) -> Int:
    var an = -num if num < 0 else num
    var ad = -den if den < 0 else den
    var g = gcd3(an, ad)
    if g == 0:
        return num
    return num / g
