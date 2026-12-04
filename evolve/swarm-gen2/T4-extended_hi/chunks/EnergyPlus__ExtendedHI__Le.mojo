from std.math import isnan, isinf

def Le(T: Float64) raises -> Float64:
    comptime Ttrip = 273.16
    comptime E0v = 2.3740e6
    comptime rgasv = 461.0
    comptime cvv = 1418.0
    comptime cvl = 4119.0
    return E0v + (cvv - cvl) * (T - Ttrip) + rgasv * T
