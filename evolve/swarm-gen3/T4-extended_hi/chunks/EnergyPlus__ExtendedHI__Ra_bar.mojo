from std.math import pow

def Ra_bar(Tf: Float64, Ta: Float64) raises -> Float64:
    comptime sigma: Float64 = 5.67e-8
    comptime epsilon: Float64 = 0.97
    comptime hc: Float64 = 11.6
    comptime phi_rad: Float64 = 0.79
    var hr: Float64 = epsilon * phi_rad * sigma * (pow(Tf, 2.0) + pow(Ta, 2.0)) * (Tf + Ta)
    return 1.0 / (hc + hr)
