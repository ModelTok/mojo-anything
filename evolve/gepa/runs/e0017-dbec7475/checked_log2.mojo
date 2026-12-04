from std.math import log2


def checked_log2(x: Float64) raises -> Float64:
    if x <= 0.0:
        raise Error("non-positive")
    return log2(x)
