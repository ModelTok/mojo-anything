from std.math import exp, log, sqrt, sin, cos, tan, pow, fabs

def Le(T: Float64) raises -> Float64:
    comptime Ttrip = 273.16
    comptime E0v = 2.3740e6
    comptime rgasv = 461.
    comptime cvv = 1418.
    comptime cvl = 4119.
    return E0v + (cvv - cvl) * (T - Ttrip) + rgasv * T
