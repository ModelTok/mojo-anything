from stdlib.math import pow

def Ra_bar(Tf: Float64, Ta: Float64) raises -> Float64:
    comptime sigma = 5.67e-8
    comptime epsilon = 0.97
    comptime hc = 11.6
    comptime phi_rad = 0.79
    var hr = epsilon * phi_rad * sigma * (pow(Tf, 2.0) + pow(Ta, 2.0)) * (Tf + Ta)
    return 1.0 / (hc + hr)
