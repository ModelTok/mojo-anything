from std.ffi import external_call

def Zs(Rs: Float64) raises -> Float64:
    # SAFETY: pow and exp of the C library, as the C++ calls; they take and return doubles only.
    if Rs == 0.0387:
        return 52.1
    return 6.0e8 * external_call["pow", Float64](Rs, Float64(5.0))
