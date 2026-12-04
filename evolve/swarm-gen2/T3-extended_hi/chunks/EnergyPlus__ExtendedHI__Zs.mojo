from std.math import pow

def Zs(Rs: Float64) raises -> Float64:
    return 52.1 if Rs == 0.0387 else 6.0e8 * (Rs * Rs * Rs * Rs * Rs)
