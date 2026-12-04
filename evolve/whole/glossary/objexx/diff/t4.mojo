from objexx.Fmath import min_, max_, abs_, sign, nint, nint64, mod, pow_2, pow_3, pow_7, root_4, CEILING, square


def main():
    var nan = Float64(0) / Float64(0)
    print(min_(1.0, nan), min_(nan, 1.0), min_(Float32(1.0), Float32(nan)), max_(1.0, 2.0, 3.0, 4.0, 5.0))
    print(min_(Int32(3), Int32(2)), abs_(-0.0), sign(-2.0), sign(3.0, -1.0), nint(2.5), nint(-2.5), nint64(1e12 + 0.5))
    print(mod(7.5, -2.0), mod(Int32(-7), Int32(2)), mod(Float32(7.5), Float32(2.0)), pow_2(3), pow_3(1.1), pow_7(1.1))
    print(root_4(16.0), root_4(Int32(17)), CEILING(1.2), square(Int64(5)), nint(nan), nint(1e300))
    var i: Int = 4
    print(pow_2(i), mod(i, 3))
