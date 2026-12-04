from std.ffi import external_call

def Ra(Ts: Float64, Ta: Float64) raises -> Float64:
    # SAFETY: pow and exp of the C library, as the C++ calls; they take and return doubles only.
    var sigma: Float64 = 5.67e-8
    var epsilon: Float64 = 0.97
    var hc: Float64 = 17.4
    var phi_rad: Float64 = 0.85
    var hr = epsilon * phi_rad * sigma * (external_call["pow", Float64](Ts, Float64(2.0)) + external_call["pow", Float64](Ta, Float64(2.0))) * (Ts + Ta)
    return 1.0 / (hc + hr)
