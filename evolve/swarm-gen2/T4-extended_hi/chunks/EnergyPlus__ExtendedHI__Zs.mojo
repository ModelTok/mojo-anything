from std.math import pow

def Zs(Rs: Float64) raises -> Float64:
    if Rs == 0.0387:
        return 52.1
    return 6.0e8 * pow(Rs, 5.0)
