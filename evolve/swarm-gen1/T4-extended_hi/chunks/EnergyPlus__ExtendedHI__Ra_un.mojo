from std.math import pow

def Ra_un(Ts: Float64, Ta: Float64) raises -> Float64:
    comptime sigma = 5.67e-8
    comptime epsilon = 0.97
    comptime hc = 12.3
    comptime phi_rad = 0.80
    var hr = epsilon * phi_rad * sigma * (pow(Ts, 2.0) + pow(Ta, 2.0)) * (Ts + Ta)
    return 1.0 / (hc + hr)
