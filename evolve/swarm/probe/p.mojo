def solve[F: def(Float64) raises -> Float64](x0: Float64, x1: Float64, mut flag: Int32, mut xres: Float64, f: F) raises:
    var a = x0
    var b = x1
    for _ in range(60):
        var m = (a + b) / 2.0
        if f(a) * f(m) <= 0.0:
            b = m
        else:
            a = m
    xres = a
    flag = 1


def inner(a: Float64) raises -> Float64:
    var r: Float64 = 0
    var fl: Int32 = 0

    def g(t: Float64) raises {imm} -> Float64:
        return t - a

    solve(0.0, 10.0, fl, r, g)
    return r


def outer(a: Float64) raises -> Float64:
    var r: Float64 = 0
    var fl: Int32 = 0

    def g(t: Float64) raises {imm} -> Float64:
        return inner(t) - a

    solve(0.0, 10.0, fl, r, g)
    return r


def main() raises:
    print(outer(3.0))
