from unit import FloatFn, ScaleOffset, scale_then_offset


def main():
    var f = scale_then_offset(2.0, 1.5)
    print(f.call(3.0))
    print(f.call(0.0))
